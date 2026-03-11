----

maca p ppu d

lmdeploy serve proxy \
  --server-name 10.201.6.10 \
  --server-port 8000 \
  --routing-strategy "min_expected_latency" \
  --serving-strategy DistServe \
  --log-level INFO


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