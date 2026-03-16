#!/bin/bash

# ==============================
# 批量 Benchmark：输入/输出长度 × 并发数 组合测试
# ==============================

API_IP="s-20260313180335-plmqg.ailab-sys.pjh-service.org.cn"
API_PORT=80
MODEL_NAME="kimi-k2.5"
DATASET_PATH="/root/dataset/ShareGPT_V3_unfiltered_cleaned_split.json"
TOKENIZER_PATH="/root/kimi-2.5-tokenizer"
NUM_PROMPTS=512
RANDOM_RANGE_RATIO=0.1
REQUEST_RATE=64
PYTHON="python"

# ==============================
# 测试矩阵定义
# 格式: "输入长度:输出长度"
# ==============================
# IO_CONFIGS=("2048:8192" "8192:2048")
IO_CONFIGS=("1024:1024" "16384:2048")
CONCURRENCIES=(16 32 64 128)

# 检查数据集
if [ ! -f "$DATASET_PATH" ]; then
    echo "Error: Dataset not found at $DATASET_PATH"
    exit 1
fi

TOTAL=$((${#IO_CONFIGS[@]} * ${#CONCURRENCIES[@]}))
CURRENT=0

for io in "${IO_CONFIGS[@]}"; do
    INPUT_LEN="${io%%:*}"
    OUTPUT_LEN="${io##*:}"

    for CONCURRENCY in "${CONCURRENCIES[@]}"; do
        CURRENT=$((CURRENT + 1))
        echo ""
        echo "============================================"
        echo "  [$CURRENT/$TOTAL] input=${INPUT_LEN} output=${OUTPUT_LEN} concurrency=${CONCURRENCY}"
        echo "============================================"

        OUTPUT_FILE="result_in${INPUT_LEN}_out${OUTPUT_LEN}_c${CONCURRENCY}.jsonl"

        $PYTHON benchmark.py \
            --host "$API_IP" \
            --port "$API_PORT" \
            --model "$MODEL_NAME" \
            --dataset-path "$DATASET_PATH" \
            --tokenizer "$TOKENIZER_PATH" \
            --num-prompts "$NUM_PROMPTS" \
            --random-input-len "$INPUT_LEN" \
            --random-output-len "$OUTPUT_LEN" \
            --random-range-ratio "$RANDOM_RANGE_RATIO" \
            --request-rate "$REQUEST_RATE" \
            --max-concurrency "$CONCURRENCY" \
            --output-file "$OUTPUT_FILE"

        echo ""
        echo "  Result saved to $OUTPUT_FILE"
        echo "  Cooling down 10s..."
        sleep 10
    done
done

echo ""
echo "============================================"
echo "  All $TOTAL benchmarks completed!"
echo "============================================"
