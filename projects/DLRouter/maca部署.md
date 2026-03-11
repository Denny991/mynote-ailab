
## 部署

```shell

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


# 镜像
cr.metax-tech.com/public-ai-release/maca/vllm-metax:0.14.0-maca.ai3.5.3.102-torch2.8-py312-ubuntu22.04-amd64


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

vllm serve /datapool/tangzhiyi/data/Qwen3-32B \
--tensor-parallel-size 8 \
--trust-remote-code \
--max-model-len 32768 \
--gpu-memory-utilization 0.9 \
--dtype bfloat16


curl http://localhost:8000/v1/chat/completions \
    -H "Content-Type: application/json" \
    -d '{
        "model": "/datapool/tangzhiyi/data/Qwen3-32B",
        "messages": [{"role": "user", "content": "你好，请介绍一下你自己"}]
    }'


pkill -f "vllm serve"


# 1. 在 10.201.6.10 启动 DLRouter（单节点模式）
dlrouter \
  --server_name 10.201.6.10 \
  --server_port 8000 \
  --routing_strategy min_observed_latency \
  --serving_strategy hybrid \
  --log_level DEBUG

# 2. 注册 vLLM 节点（另一个终端执行）
curl -X POST http://10.201.6.10:8000/nodes/add \
  -H "Content-Type: application/json" \
  -d '{"url": "http://10.201.6.5:8000"}'

# 3. 验证
curl http://10.201.6.10:8000/nodes/status


# 现在通过 DLRouter 访问 vLLM
curl http://10.201.6.10:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "/datapool/tangzhiyi/data/Qwen3-32B",
    "messages": [{"role": "user", "content": "你好，请介绍一下你自己"}],
    "tool_choice": "none"
  }'

```

![alt text](image.png)