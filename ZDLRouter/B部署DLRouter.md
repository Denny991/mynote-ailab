
## 创建新容器部署

### ppu

```shell
docker run --privileged=true \
  --name lt_hetero_proxy \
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
  -w /datapool/tangzhiyi/hetero_ppu \
  v1.5.2-pytorch2.6.0-ubuntu24.04-cuda12.6-vllm0.8.5-py312:v1

```

#### 方式一/pythonPath
```shell
# 终端1

docker exec -it lt_ppu bash

pip uninstall lmdeploy 

export PYTHONPATH="/mnt/datapool/lt/hetero_ppu/dev/lmdeploy:$PYTHONPATH"
# export PYTHONPATH="/datapool/lt/hetero_maca/dev/lmdeploy:$PYTHONPATH"
python -c "import lmdeploy; print(lmdeploy.__file__)"


# 传过去之后
cd /mnt/datapool/lt/hetero_ppu/dev/DLRouter
pip install -e .


dlrouter \
  --server-name 10.201.6.24 \
  --server-port 8000 \
  --routing-strategy "min_expected_latency" \
  --serving-strategy DistServe \
  --log-level INFO


# 终端2

docker exec -it lt_ppu bash

pip uninstall lmdeploy 
export PYTHONPATH="/mnt/datapool/lt/hetero_ppu/dev/lmdeploy:$PYTHONPATH"
python -c "import lmdeploy; print(lmdeploy.__file__)"
export SLIME_VISIBLE_DEVICES=mlx5_bond_0

python -m lmdeploy serve api_server \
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



### maca

```shell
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
-w /datapool/tangzhiyi/hetero_ppu \
v1.5.2-pytorch2.6.0-ubuntu24.04-cuda12.6-vllm0.8.5-py312:v1


# 终端1
docker exec -it lt_maca bash

# 方案一 不行
# 方案二：
pip uninstall lmdeploy 

cat > setup.sh << 'EOF'
#!/bin/bash
unset PIP_INDEX_URL
cd /datapool/tangzhiyi/hetero_maca/dev/lmdeploy && \
LMDEPLOY_TARGET_DEVICE=maca pip3 install -e . && \
cd /datapool/tangzhiyi/hetero_maca/dev/dlinfer && \
pip3 install -r requirements/maca/full.txt && \
DEVICE=maca python3 setup.py develop && \
pip install dlslime==0.0.1.post10
EOF

chmod +x setup.sh && ./setup.sh
python -c "import lmdeploy; print(lmdeploy.__file__)"

export SLIME_VISIBLE_DEVICES=mlx5_bond_0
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



# 终端2 测试
curl -X POST "http://10.201.6.10:8000/v1/completions" \
-H "Content-Type: application/json" \
-d '{"model": "pd_test", "temperature":0, "prompt": "Shanghai is a city that ", "max_tokens": 128, "stream": false}'
```
![alt text](image.png)




cat > setup.sh << 'EOF'
#!/bin/bash
unset PIP_INDEX_URL
cd /datapool/tangzhiyi/hetero_maca/dev/lmdeploy && \
LMDEPLOY_TARGET_DEVICE=maca pip3 install -e . && \
cd /datapool/tangzhiyi/hetero_maca/dev/dlinfer && \
pip3 install -r requirements/maca/full.txt && \
DEVICE=maca python3 setup.py develop && \
pip install dlslime==0.0.1.post10
EOF

chmod +x setup.sh && ./setup.sh
python -c "import lmdeploy; print(lmdeploy.__file__)"

export SLIME_VISIBLE_DEVICES=mlx5_bond_0
lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.10 \
  --server-port 23333 \
  --role Decode \
  --proxy-url http://10.201.6.10:8000 \
  --backend pytorch \
  --device maca \
  --cache-block-seq-len 16 \
  --tp 4