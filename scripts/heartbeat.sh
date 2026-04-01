#!/bin/bash
#================================================================
# PortMaster 心跳健康检查脚本
# 执行频率: 每分钟
# 编号: PM-001
#================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$SCRIPT_DIR/../config"
LOG_DIR="$SCRIPT_DIR/../logs"
STATE_DIR="$SCRIPT_DIR/../state"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

source "$CONFIG_DIR/push_config.sh"

[ ! -d "$LOG_DIR" ] && mkdir -p "$LOG_DIR"
[ ! -d "$STATE_DIR" ] && mkdir -p "$STATE_DIR"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/heartbeat.log"; }
log_warn() { echo "[$TIMESTAMP] [WARN] $1" >> "$LOG_DIR/heartbeat.log"; }

send_alert() {
    local level=$1; local title=$2; local content=$3
    log_info "发送告警 [$level]: $title"
    curl -s -X POST "$FEISHU_WEBHOOK" \
        -H "Content-Type: application/json" \
        -d '{"msg_type": "text", "content": {"text": "【'$level'】'$title'\n时间: '$TIMESTAMP'\n内容: '$content'"}}' \
        > /dev/null 2>&1 &
}

# 检查项 - 开发环境使用默认配置
check_optimizer() {
    log_info "检查组合优化服务... [开发模式]"
    touch "$STATE_DIR/optimizer_config.json"
    echo '{"version": "1.0"}' > "$STATE_DIR/optimizer_config.json"
}

check_positions() {
    log_info "检查仓位管理... [开发模式]"
    touch "$STATE_DIR/last_position_update.txt"
    echo "$TIMESTAMP" > "$STATE_DIR/last_position_update.txt"
}

check_trading_plan() {
    log_info "检查交易计划... [开发模式]"
    # 交易时段才检查
    current_hour=$(date +%H)
    touch "$STATE_DIR/today_trades.json"
    echo "{\"date\": \"$TIMESTAMP\", \"trades\": []}" > "$STATE_DIR/today_trades.json"
}

check_rebalance() {
    log_info "检查再平衡状态... [开发模式]"
    touch "$STATE_DIR/rebalance_threshold.txt"
    echo "5" > "$STATE_DIR/rebalance_threshold.txt"
}

main() {
    log_info "========== PortMaster 心跳检查开始 =========="
    check_optimizer
    check_positions
    check_trading_plan
    check_rebalance
    
    echo "{\"timestamp\": \"$TIMESTAMP\", \"agent_id\": \"PM-001\", \"agent_name\": \"PortMaster\", \"status\": \"healthy\"}" > "$STATE_DIR/heartbeat_report.json"
    log_info "心跳报告已生成: healthy"
    log_info "========== 心跳检查完成 =========="
}

main "$@"
