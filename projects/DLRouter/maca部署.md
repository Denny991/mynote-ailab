# MACA + vLLM + DLRouter 部署文档

本文整理了在 MACA 环境下部署 `vLLM` 节点并接入 `DLRouter` 的最小可用流程。

## 1. 前置条件

- 宿主机已安装 Docker，且具备对应设备节点权限（如 `/dev/mxcd`、`/dev/infiniband`）。
- 模型目录已就绪（示例使用 `/datapool/tangzhiyi/data/Qwen3-32B`）。
- `DLRouter` 代码可运行（建议先在项目根目录执行 `pip install -e .`）。

## 2. 镜像说明

- MACA 基础镜像：
  `crpi-4crprmm5baj1v8iv.cn-hangzhou.personal.cr.aliyuncs.com/lmdeploy_dlinfer/maca:latest`
- vLLM-MACA 镜像：
  `cr.metax-tech.com/public-ai-release/maca/vllm-metax:0.14.0-maca.ai3.5.3.102-torch2.8-py312-ubuntu22.04-amd64`

## 3. 启动容器

### 3.1 启动 DLRouter 运行容器（可选）

如果你希望在容器内启动 DLRouter，可使用：

```bash
docker run -itd \
  --privileged \
  --ipc host \
  --cap-add SYS_PTRACE \
  --device=/dev/mem \
  --device=/dev/dri \
  --device=/dev/mxcd \
  --device=/dev/infiniband \
  --group-add video \
  --network=host \
  --shm-size 400g \
  --ulimit memlock=-1 \
  --security-opt seccomp=unconfined \
  --security-opt apparmor=unconfined \
  -h "$(hostname)" \
  --name lt_maca_proxy \
  -v /mnt:/mnt \
  -v /datapool:/datapool \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -w /datapool/lt \
  --entrypoint /bin/bash \
  "crpi-4crprmm5baj1v8iv.cn-hangzhou.personal.cr.aliyuncs.com/lmdeploy_dlinfer/maca:latest"
```

### 3.2 启动 vLLM 容器

```bash
docker run -itd \
  --privileged \
  --ipc host \
  --cap-add SYS_PTRACE \
  --device=/dev/mem \
  --device=/dev/dri \
  --device=/dev/mxcd \
  --device=/dev/infiniband \
  --group-add video \
  --network=host \
  --shm-size 400g \
  --ulimit memlock=-1 \
  --security-opt seccomp=unconfined \
  --security-opt apparmor=unconfined \
  -h "$(hostname)" \
  --name lt_maca_vllm \
  -v /mnt:/mnt \
  -v /datapool:/datapool \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -w /datapool/lt \
  --entrypoint /bin/bash \
  "cr.metax-tech.com/public-ai-release/maca/vllm-metax:0.14.0-maca.ai3.5.3.102-torch2.8-py312-ubuntu22.04-amd64"
```

进入容器：

```bash
docker exec -it lt_maca_vllm bash
```

## 4. 启动 vLLM 服务

在 `lt_maca_vllm` 容器内执行：

```bash
vllm serve /datapool/tangzhiyi/data/Qwen3-32B \
  --tensor-parallel-size 8 \
  --trust-remote-code \
  --max-model-len 32768 \
  --gpu-memory-utilization 0.9 \
  --dtype bfloat16
```

本地自测（在 vLLM 所在机器执行）：

```bash
curl http://localhost:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "/datapool/tangzhiyi/data/Qwen3-32B",
    "messages": [{"role": "user", "content": "你好，请介绍一下你自己"}]
  }'
```

停止 vLLM：

```bash
pkill -f "vllm serve"
```

## 5. 启动 DLRouter（vLLM 后端）

示例：在 `10.201.6.10` 启动路由服务。

```bash
dlrouter \
  --backend vllm \
  --server_name 10.201.6.10 \
  --server_port 8000 \
  --routing_strategy min_observed_latency \
  --serving_strategy hybrid \
  --log_level DEBUG
```

说明：

- `--backend vllm`：使用 vLLM 适配器。
- `--serving_strategy hybrid`：vLLM 场景下使用该模式即可。

## 6. 注册 vLLM 节点并验证

在另一个终端执行（将 `10.201.6.5` 替换为 vLLM 节点地址）：

```bash
curl -X POST http://10.201.6.10:8000/nodes/add \
  -H "Content-Type: application/json" \
  -d '{"url": "http://10.201.6.5:8000"}'
```

查看节点状态：

```bash
curl http://10.201.6.10:8000/nodes/status
```

通过 DLRouter 转发请求：

```bash
curl http://10.201.6.10:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "/datapool/tangzhiyi/data/Qwen3-32B",
    "messages": [{"role": "user", "content": "你好，请介绍一下你自己"}],
    "tool_choice": "none"
  }'
```

## 7. 常见问题

- 节点注册成功但不可用：
  先检查 `curl http://<vllm节点>:8000/health` 是否返回 200。
  如：curl http://10.201.6.10:8000/nodes/status
- `nodes/status` 无节点或反复掉线：
  检查 DLRouter 与 vLLM 之间网络连通性、端口、防火墙策略。
- 模型名不匹配：
  先请求 `http://<vllm节点>:8000/v1/models`，以返回的 `id` 为准填写 `model` 字段。
