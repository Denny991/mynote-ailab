

```shell
cd /datapool/tangzhiyi/hetero_maca/dev/lmdeploy && \
LMDEPLOY_TARGET_DEVICE=maca pip3 install -e . && \
cd /datapool/tangzhiyi/hetero_maca/dev/dlinfer && \
pip3 install -r requirements/maca/full.txt && \
DEVICE=maca python3 setup.py develop && \
pip install dlslime==0.0.1.post10



# 配置ix 环境

cd /datapool/tangzhiyi/tianshu/lmdeploy && \
LMDEPLOY_TARGET_DEVICE=ix pip3 install -e . && \
cd /datapool/tangzhiyi/tianshu/dlinfer && \
pip3 install -r requirements/ix/full.txt && \
DEVICE=ix python3 setup.py develop && \
pip install dlslime==0.0.1.post10


CUDA_VISIBLE_DEVICES=4,5,6,7 lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.17 \
  --server-port 23333 \
  --role Prefill \
  --proxy-url http://10.201.6.10:8000 \
  --backend pytorch \
  --device cuda \
  --cache-block-seq-len 16 \
  --tp 4

 docker run -td
    -v /usr/src:/usr/src 
    -v /lib/modules:/lib/modules   
    -v /dev:/dev  
    -v /share:/share  
    -v /data:/data    
    -v /datapool:/datapool    
    -w /datapool/tangzhiyi/tianshu     
    --name lt_tianshou   
    --network host 
    --privileged    
    --cap-add=ALL     
    --ipc=host      
    --pid=host      
    --group-add=video     
    -p 12000-13000:12000-13000   
    corex:4.2.0  /bin/bash

docker run -td \
     -v /usr/src:/usr/src \
     -v /lib/modules:/lib/modules \
     -v /dev:/dev \
     -v /share:/share \
     -v /data:/data \
     -v /datapool:/datapool \
     -w /datapool/tangzhiyi/tianshu \
     --name lt_test \
     --network host \
     --privileged \
     --cap-add=ALL \
     --ipc=host \
     --pid=host \
     --group-add=video \
     -p 12000-13000:12000-13000 \
     tianshu_image:latest  /bin/bash

docker commit 3eb339171e15 tianshou_image:latest


dlrouter --server_name 10.201.6.10 --server_port 8000 --routing_strategy "min_expected_latency" --serving_strategy distserve

dlrouter --server_name 10.201.6.10 --server_port 8000 --routing_strategy "round_robin" --serving_strategy distserve

dlrouter --server_name 10.201.6.10 --server_port 8000 --routing_strategy "min_observed_latency" --serving_strategy distserve

dlrouter --server_name 10.201.6.10 \
         --server_port 8000 \
         --routing_strategy "min_observed_latency" \
         --serving_strategy distserve \
         --log_level DEBUG


dlrouter --server_name 10.201.6.10 --server_port 8000 --routing_strategy "random" --serving_strategy distserve

lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.10 \
  --server-port 23333 \
  --role Prefill \
  --proxy-url http://10.201.6.10:8000 \
  --backend pytorch \
  --device maca \
  --cache-block-seq-len 16 \
  --tp 4

lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.5 \
  --server-port 23333 \
  --role Prefill \
  --proxy-url http://10.201.6.10:8000 \
  --backend pytorch \
  --device maca \
  --cache-block-seq-len 16 \
  --tp 4

CUDA_VISIBLE_DEVICES=0,1,2,3 lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.26 \
  --server-port 23333 \
  --role Decode \
  --proxy-url http://10.201.6.10:8000 \
  --backend pytorch \
  --device cuda \
  --cache-block-seq-len 16 \
  --tp 4


CUDA_VISIBLE_DEVICES=4,5,6,7 lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.26 \
  --server-port 23334 \
  --role Decode \
  --proxy-url http://10.201.6.10:8000 \
  --backend pytorch \
  --device cuda \
  --cache-block-seq-len 16 \
  --tp 4


dlrouter --server_name 10.201.6.10 --server_port 8000 --routing_strategy "min_expected_latency" --serving_strategy distserve