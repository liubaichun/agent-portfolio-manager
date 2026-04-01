#!/bin/bash
#================================================================
# PortMaster 组合优化脚本
# 基于因子分析和风险分析结果生成组合建议
#================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DATA_DIR="$SCRIPT_DIR/../../data-engineer/data"
FACTOR_REPORT="$SCRIPT_DIR/../../quant-researcher/reports"
RISK_REPORT="$SCRIPT_DIR/../../risk-officer/reports"
REPORT_DIR="$SCRIPT_DIR/../reports"
LOG_DIR="$SCRIPT_DIR/../logs"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

source "$SCRIPT_DIR/../../data-engineer/config/push_config.sh"

[ ! -d "$REPORT_DIR" ] && mkdir -p "$REPORT_DIR"
[ ! -d "$LOG_DIR" ] && mkdir -p "$LOG_DIR"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/portfolio_optimize.log"; }
log_error() { echo "[$TIMESTAMP] [ERROR] $1" >> "$LOG_DIR/portfolio_optimize.log"; }

#================================================================
# 组合优化
#================================================================
optimize_portfolio() {
    python3 << 'EOF'
import pandas as pd
import numpy as np
import glob
import os
import json
from datetime import datetime

DATA_DIR = "/root/.openclaw/workspace/data-engineer/data"
FACTOR_REPORT = "/root/.openclaw/workspace/quant-researcher/reports"
RISK_REPORT = "/root/.openclaw/workspace/risk-officer/reports"

# 获取最新分析报告
factor_file = sorted(glob.glob(f"{FACTOR_REPORT}/factor_analysis_*.json"))[-1] if glob.glob(f"{FACTOR_REPORT}/factor_analysis_*.json") else None
risk_file = sorted(glob.glob(f"{RISK_REPORT}/risk_analysis_*.json"))[-1] if glob.glob(f"{RISK_REPORT}/risk_analysis_*.json") else None

if not factor_file or not risk_file:
    print("ERROR: 缺少分析报告")
    exit(1)

# 读取分析结果
with open(factor_file, 'r') as f:
    factors = json.load(f)

with open(risk_file, 'r') as f:
    risks = json.load(f)

# 创建评分字典
factor_scores = {f['symbol']: f['score'] for f in factors}
risk_scores = {r['symbol']: r['risk_score'] for r in risks}

# 综合评分 = 因子评分 - 风险评分
portfolio = []
for f in factors:
    sym = f['symbol']
    risk = next((r for r in risks if r['symbol'] == sym), None)
    
    if risk:
        # 综合评分 = 因子评分 * (100 - 风险评分) / 100
        composite = int(f['score'] * (100 - risk['risk_score']) / 100)
        
        portfolio.append({
            "symbol": sym,
            "factor_score": f['score'],
            "risk_score": risk['risk_score'],
            "composite": composite,
            "signal": f['signal'],
            "close": f['close']
        })

# 按综合评分排序
portfolio.sort(key=lambda x: x['composite'], reverse=True)

# 推荐仓位（示例：10万资金）
total_capital = 100000
max_positions = 5
per_position = total_capital / max_positions

recommendations = []
for i, p in enumerate(portfolio[:max_positions]):
    shares = int(per_position / p['close'] / 100) * 100  # 整手
    amount = shares * p['close']
    weight = amount / total_capital * 100
    
    recommendations.append({
        "rank": i + 1,
        "symbol": p['symbol'],
        "close": p['close'],
        "shares": shares,
        "amount": round(amount, 2),
        "weight": round(weight, 1),
        "signal": p['signal']
    })

# 保存推荐
result_file = f"/root/.openclaw/workspace/portfolio-manager/reports/portfolio_{datetime.now().strftime('%Y%m%d')}.json"
with open(result_file, 'w', encoding='utf-8') as f:
    json.dump({
        "recommendations": recommendations,
        "total_capital": total_capital,
        "timestamp": datetime.now().strftime('%Y-%m-%d %H:%M:%S')
    }, f, ensure_ascii=False, indent=2)

# 输出
print("SUCCESS")
print(f"TOP:{len(recommendations)}")
for r in recommendations:
    print(f"REC:{r['rank']}:{r['symbol']}:{r['close']}:{r['shares']}股:{r['weight']}%:{r['signal']}")

EOF
}

#================================================================
# 主流程
#================================================================
main() {
    log_info "========== PortMaster 组合优化开始 =========="
    
    result=$(optimize_portfolio)
    
    if [[ "$result" == SUCCESS* ]]; then
        rec_lines=$(echo "$result" | grep "^REC")
        
        message="【PortMaster 组合优化建议】
$TIMESTAMP
═══════════════════════════════

💰 模拟组合（10万元，分5只）：

"
        
        total_weight=0
        while IFS=: read -r _ rank sym close shares weight signal; do
            if [ -n "$sym" ]; then
                message+="\n$rank. $sym | $close元"
                message+="\n   买入: $shares 股 | 权重: $weight% | $signal"
                total_weight=$(echo "$total_weight + $weight" | bc)
            fi
        done <<< "$rec_lines"
        
        message+="\n═══════════════════════════════"
        message+="\n📊 组合概览："
        message+="\n• 股票数量: 5只"
        message+="\n• 总仓位: ${total_weight}%"
        message+="\n• 选股逻辑: Alpha因子 - 风险评分"
        message+="\n⚠️ 仅供参考，不构成投资建议"
        
        # 推送
        curl -s -X POST "$FEISHU_WEBHOOK" \
            -H "Content-Type: application/json" \
            -d "{\"msg_type\": \"text\", \"content\": {\"text\": \"$message\"}}" \
            > /dev/null 2>&1 &
        
        echo "✅ 组合优化完成"
    else
        log_error "组合优化失败"
        echo "❌ 组合优化失败"
    fi
    
    log_info "========== PortMaster 组合优化完成 =========="
}

main "$@"
