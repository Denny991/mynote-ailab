## 整体执行流程

```mermaid
sequenceDiagram
    participant Client as 客户端
    participant Frontend as Frontend
    participant PR as PrefillRouter
    participant DR as DecodeRouter
    participant DW as DecodeWorker
    participant PQ as PrefillQueue
    participant PW as PrefillWorker
    participant KVBM as KVBM
    participant NIXL as NIXL
    
    Client->>Frontend: HTTP请求
    Frontend->>Frontend: 预处理(分词、验证)
    Frontend->>PR: 预处理后请求
    
    PR->>KVBM: 查询KV缓存状态
    KVBM-->>PR: 返回缓存命中信息
    
    alt 需要远程Prefill
        PR->>DW: 路由请求
        DW->>KVBM: 预分配KV块
        DW->>PQ: 放入RemotePrefillRequest
        PQ->>PW: 分配预填充任务
        PW->>PW: 执行Prefill
        PW->>NIXL: 传输KV缓存
        NIXL->>DW: 写入预分配块
        PW->>DW: 发送完成通知
        DW->>DW: 执行Decode
        DW-->>Frontend: 返回生成结果
    else 本地Prefill
        PR->>DR: 路由请求
        DR->>DW: 选择DecodeWorker
        DW->>DW: 执行本地Prefill
        DW->>DW: 执行Decode
        DW-->>Frontend: 返回生成结果
    end
    
    Frontend-->>Client: HTTP响应
```


![Alt text](../../assets/images/image-3.png)



## 在 vLLM 引擎下，PD 分离流程可分为以下五个核心阶段：

### 第一阶段：Frontend 接入与智能决策
- **请求标准化**：Frontend 接收 HTTP 请求，完成 Chat Template 应用和 Tokenization。
- **前缀探测**：PrefillRouter 访问全局 KVBM 注册表。如果探测到该请求的前缀在某个 Decode Worker 上已有高命中缓存，则直接路由到该 Worker。
- **分离决策**：如果 Prompt 较长且无有效缓存，PrefillRouter 会标记该请求进入分离模式，并先将其发给 Prefill 队列。

### 第二阶段：vLLM Prefill 任务执行
- **计算阶段**：PrefillWorkerHandler 接收请求。由于只需预填充，请求的 max_tokens 会被临时设为 1。
- **物理存储**：vLLM 的 AsyncLLM 执行计算，其 P-端 KVBM（KV 块管理器）在 GPU 显存中分配物理块并存储计算结果。
- **元数据产出**：计算完成后，P 实例返回 disaggregated_params。这是一个关键的元数据对象，记录了 KV 数据在 P 实例显存中的块标识和物理地址，它就像一份“提货单”。

### 第三阶段：元数据注入与二次路由
- **上下文补全**：PrefillRouter 接收到 P 实例的“提货单”后，将其挂载到请求的 prefill_result 字段中。
- **握手信息准备**：同时从 ModelManager 获取 P 实例的 BootstrapInfo（包含主机 IP、端口和握手 Room ID），并将其注入请求，以便 D 实例能“找得到” P 实例。
- **路由到 D**：经过补全的请求被发送给选定的 Decode Worker。

### 第四阶段：NIXL 极速 KV 传输
- **空间占位**：D-端 KVBM 接收到包含元数据的请求后，立即在本地 GPU 显存中分配出相同大小的空坑位。
- **硬件直传**：D 实例根据注入的握手信息连接 P 实例。随后调用 NIXL 硬件库。
- **GPU-to-GPU**：数据不经过 CPU 拷贝，直接通过 NVLink 或 RDMA 网络从 P 实例显存搬运到 D 实例对应的预留坑位中。

### 第五阶段：vLLM 持续解码
- **接力生成**：数据落位后，DecodeWorkerHandler 调用 vLLM 的 AsyncLLM 引擎。引擎直接从本地 KV 缓存中读取上下文，开始逐个生成后续 Token。
- **流式响应**：生成的 Token 实时流回 Frontend，最终返回给客户端。


----


## 相关问题：
 
### 1. 怎么二次路由DecodeWorker ？？
DecodeWorker的选择是基于一个成本函数来计算的，主要考虑以下因素：

1. KV缓存重叠度 ：
   
   - 计算请求输入tokens与每个worker现有KV缓存的重叠程度
   - 重叠度高意味着需要重新计算的内容少，性能更好
2. 负载状况 ：
   
   - 评估每个worker的当前活跃序列数量
   - 考虑每个worker的可用资源和处理能力

![Alt text](../../assets/images/image-2.png)

---

### 2.关键环节说明：
查询前缀命中率

路由不再是盲目的。KVBM（Key-Value Block Manager）维护了一个全局的基数树（Radix Tree），用于记录哪些 Token 前缀已被哪些 Worker 缓存。  
- 如果前缀命中率极高，Router 会倾向于直接将请求发送给对应的 Decode Worker，从而避免 Prefill → Decode（P-D）阶段的转移开销。

智能决策分流

系统根据请求特征动态选择执行模式：

- 本地模式：适用于短文本或高缓存命中率的请求，跳过 PD 分离逻辑，显著降低端到端延迟。
- 分离模式：适用于长文本请求，充分发挥 Prefill（P）实例的高吞吐能力，提升整体系统吞吐量。

NATS 任务分发

在 PD（Prefill-Decouple）模式下：
- Prefill 请求通常被推入一个高可靠消息队列（NATS）；
- 集群中空闲的 P 实例通过抢占机制消费该队列，实现动态负载均衡。

元数据同步 

Prefill 实例完成计算后，会执行以下元数据注册操作：
- 将关键握手信息写入 ETCD（用于后续 NIXL 协议协商）；
- 将 KV 缓存的前缀与位置信息注册到 KVBM 全局注册表，供 Router 在后续请求中进行高效路由。

返回给 Frontend 的 disaggregated_params 是启动 Decode 阶段的“钥匙”，包含定位远程 KV 缓存所需的所有元信息。

NIXL GPU-to-GPU 传输 

这是 Dynamo 架构性能领先的核心技术：
- KV 数据不经过 CPU 内存拷贝；
- 而是通过 NVLink 或高速 PCIe，直接在两台机器的 GPU 显存之间传输 KV 块，极大降低通信延迟与带宽瓶颈。

KVBM 的全程护航

KVBM 在整个流程中提供端到端支持：

- P 端（Prefill）：
  - 负责将生成的 KV Cache 切分为固定大小的 Block，便于后续传输与管理。
  
- D 端（Decode）：
  - 在 NIXL 传输发起前，预先在本地 GPU 显存中分配好目标空间（“挖坑”）；
  - 确保远程 KV 块可直接落位，避免额外内存拷贝或碎片整理。
