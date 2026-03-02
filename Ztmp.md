lmdeploy serve api_server \
  /mnt/datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.24 \
  --server-port 23344 \
  --role Decode \
  --proxy-url http://10.201.6.24:8000 \
  --backend pytorch \
  --device cuda \
  --cache-block-seq-len 16 \
  --tp 4



lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.25 \
  --server-port 23333 \
  --role Prefill \
  --proxy-url http://10.201.6.24:8000 \
  --backend pytorch \
  --device maca \
  --cache-block-seq-len 16 \
  --tp 4

 lsof -i :23333

 lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.26 \
  --server-port 23333 \
  --role Decode \
  --proxy-url http://10.201.6.24:8000 \
  --backend pytorch \
  --device cuda \
  --cache-block-seq-len 16 \
  --tp 4

lmdeploy serve api_server \
  /datapool/tangzhiyi/data/Qwen3-32B \
  --model-name pd_test \
  --server-name 10.201.6.26 \
  --server-port 23333 \
  --role Decode \
  --proxy-url http://10.201.6.24:8000 \
  --backend pytorch \
  --device cuda \
  --cache-block-seq-len 16 \
  --tp 4