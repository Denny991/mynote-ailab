#!/bin/bash

# ==============================
# Benchmark 配置参数（直接在此修改）
# ==============================


# 已知跑通的：
# curl --location 'http://s-20260313180335-plmqg.ailab-sys.pjh-service.org.cn/v1/chat/completions' --header 'Authorization: Bearer {{your api key}}' --header 'Content-Type: application/json' --data '{"model":"kimi-k2.5","temperature":1.0,"stream": false,"messages":[{"role":"user","content":"hello"}]}'

# 被给的命令：
# # Download ShareGPT_V3_unfiltered_cleaned_split from https://huggingface.co/datasets/anon8231489123/ShareGPT_Vicuna_unfiltered/blob/main/ShareGPT_V3_unfiltered_cleaned_split.json
# # Download model specific tokenizer from huggingface
# python benchmark.py --host $API_IP --port $API_PORT  --model $MODEL_NAME --dataset-path /mnt/deeplink-test/caizheng/datasets/sharegpt/ShareGPT_V3_unfiltered_cleaned_split.json --tokenizer $TOKENIZER_PATH --num-prompts 1024 --random-input-len 10240 --random-output-len 2048 --random-range-ratio 0.1 --request-rate 64 --max-concurrency 256

API_IP="s-20260313180335-plmqg.ailab-sys.pjh-service.org.cn"
API_PORT=80
MODEL_NAME="kimi-k2.5"
# DATASET_PATH="/mnt/deeplink-test/caizheng/datasets/sharegpt/ShareGPT_V3_unfiltered_cleaned_split.json"
DATASET_PATH="/root/dataset/ShareGPT_V3_unfiltered_cleaned_split.json"
TOKENIZER_PATH="/root/kimi-2.5-tokenizer"   # ← 请替换为实际 tokenizer 路径
NUM_PROMPTS=1024
RANDOM_INPUT_LEN=10240
RANDOM_OUTPUT_LEN=2048
RANDOM_RANGE_RATIO=0.1
REQUEST_RATE=64
MAX_CONCURRENCY=256

# 可选：指定 Python 解释器（如使用 conda/virtualenv）
PYTHON="python"

# ==============================
# 执行 benchmark
# ==============================

echo "🚀 Starting benchmark..."
echo "Model: $MODEL_NAME | Host: $API_IP:$API_PORT"
echo "Dataset: $DATASET_PATH"
echo "Prompts: $NUM_PROMPTS | Req Rate: $REQUEST_RATE | Concurrency: $MAX_CONCURRENCY"

# 检查数据集是否存在
if [ ! -f "$DATASET_PATH" ]; then
    echo "❌ Error: Dataset not found at $DATASET_PATH"
    exit 1
fi

# 运行 benchmark.py
$PYTHON benchmark.py \
    --host "$API_IP" \
    --port "$API_PORT" \
    --model "$MODEL_NAME" \
    --dataset-path "$DATASET_PATH" \
    --tokenizer "$TOKENIZER_PATH" \
    --num-prompts "$NUM_PROMPTS" \
    --random-input-len "$RANDOM_INPUT_LEN" \
    --random-output-len "$RANDOM_OUTPUT_LEN" \
    --random-range-ratio "$RANDOM_RANGE_RATIO" \
    --request-rate "$REQUEST_RATE" \
    --max-concurrency "$MAX_CONCURRENCY"