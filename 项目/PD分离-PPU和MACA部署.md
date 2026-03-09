## 1 对于MACA
### 1.1 手动拉取镜像（验证权限+网络）
```
docker pull crpi-4crprmm5baj1v8iv.cn-hangzhou.personal.cr.aliyuncs.com/lmdeploy_dlinfer/maca:latest
```

### 1.2 启动容器
```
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
   --name lt_maca \
   -v /mnt:/mnt \
   -v /datapool:/datapool \
   -v /var/run/docker.sock:/var/run/docker.sock \
   -w /datapool/lt \
   --entrypoint /bin/bash \
   "crpi-4crprmm5baj1v8iv.cn-hangzhou.personal.cr.aliyuncs.com/lmdeploy_dlinfer/maca:latest"

```

### 1.3 容器内部操作
配置环境
创建个文件setup.sh（如下），执行下 chmod +x setup.sh && ./setup.sh
```
#!/bin/bash

### 取消指定pip index
unset PIP_INDEX_URL

cd /datapool/tangzhiyi/hetero_maca/dev/lmdeploy && \
LMDEPLOY_TARGET_DEVICE=maca pip3 install -e . && \
cd /datapool/tangzhiyi/hetero_maca/dev/dlinfer && \
pip3 install -r requirements/maca/full.txt && \
DEVICE=maca python3 setup.py develop && \
pip install dlslime==0.0.1.post10
```


## 2 对于PPU
### 2.1 PPU 操作
准备镜像：
通过25节点上：
```
docker save "v1.5.2-pytorch2.6.0-ubuntu24.04-cuda12.6-vllm0.8.5-py312:v1" -o /datapool/lt/llm_ppu_image.tar
docker load -i /datapool/lt/llm_ppu_image.tar
```

### 2.2 启动ppu 容器
```
docker run --privileged=true \
  --name lt_ppu \
  --device=/dev/alixpu_ppu0 \
  --device=/dev/alixpu_ppu1 \
  --device=/dev/alixpu \
  --device=/dev/alixpu_ctl \
  --ipc=host \
  --network=host \
  --ulimit memlock=-1 \
  --ulimit stack=67108864 \
  --init -td \
  --shm-size=500g \
  -v /mnt:/mnt \
  -v /datapool:/datapool \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -w /datapool/lt \
  v1.5.2-pytorch2.6.0-ubuntu24.04-cuda12.6-vllm0.8.5-py312:v1
```

### 2.3 容器内部进行操作
配置环境：

```
unset PIP_INDEX_URL
# 使用现成的环境：
export PYTHONPATH="/datapool/tangzhiyi/hetero_ppu/dev/lmdeploy:$PYTHONPATH"
```

候选方案：
```
unset PIP_INDEX_URL
cd /datapool/tangzhiyi/hetero_ppu/dev/lmdeploy
pip3 install -e .
```

## 3 开始启动
### 3.1 任意ppu/maca 环境上，启动Proxy
```
lmdeploy serve proxy \
  --server-name 10.201.6.24 \
  --server-port 8000 \
  --routing-strategy "min_expected_latency" \
  --serving-strategy DistServe \
  --log-level INFO
```

可能遇到端口占用问题
- 可以查看容器内进程，lsof -i :8000  kill -9 <PID>
- 更换端口 8001/......
### 3.2 启动PPU上的 P实例
```
# 启用 RDMA 网络
export SLIME_VISIBLE_DEVICES=mlx5_bond_0

# Qwen3-32B (TP=4)
lmdeploy serve api_server \
  /mnt/datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.24 \
  --server-port 23333 \
  --role Prefill \
  --proxy-url http://10.201.6.24:8000 \
  --backend pytorch \
  --device cuda \
  --cache-block-seq-len 16 \
  --tp 4
```

### 3.3 启动MACA上的 D实例
```
export SLIME_VISIBLE_DEVICES=mlx5_bond_0

# Qwen3-32B (TP=4)
lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.10 \
  --server-port 23333 \
  --role Decode \
  --proxy-url http://10.201.6.24:8000 \
  --backend pytorch \
  --device maca \
  --cache-block-seq-len 16 \
  --tp 4

```

### 3.4 测试是否正确
```
curl -X POST "http://10.201.6.24:8000/v1/completions" \
-H "Content-Type: application/json" \
-d '{"model": "pd_test", "temperature":0, "prompt": "Shanghai is a city that ", "max_tokens": 128, "stream": false}'
```


lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.25 \
  --server-port 23333 \
  --role Decode \
  --proxy-url http://10.201.6.24:8000 \
  --backend pytorch \
  --device cuda \
  --cache-block-seq-len 16 \
  --tp 4


MACA

lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.1 \
  --server-port 23333 \
  --role Prefill \
  --proxy-url http://10.201.6.24:8000 \
  --backend pytorch \
  --device maca \
  --cache-block-seq-len 16 \
  --tp 4

ppu

lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.25 \
  --server-port 23333 \
  --role Decode \
  --proxy-url http://10.201.6.24:8000 \
  --backend pytorch \
  --device cuda \
  --cache-block-seq-len 16 \
  --tp 4