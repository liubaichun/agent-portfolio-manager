#!/bin/bash
#================================================================
# PortMaster 心跳健康检查脚本
# 执行频率: 每分钟
# 编号: PM-001
#================================================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_DIR="$SCRIPT_DIR/../logs"
STATE_DIR="$SCRIPT_DIR/../state"
TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

[ ! -d "$LOG_DIR" ] && mkdir -p "$LOG_DIR"
[ ! -d "$STATE_DIR" ] && mkdir -p "$STATE_DIR"

log_info() { echo "[$TIMESTAMP] [INFO] $1" >> "$LOG_DIR/heartbeat.log"; }
log_error() { echo "[$TIMESTAMP] [ERROR] $1" >> "$LOG_DIR/heartbeat.log"; }
log_warn() { echo "[$TIMESTAMP] [WARN] $1" >> "$LOG_DIR/heartbeat.log"; }

send_alert() {
    local level=$1
    local title=$2
    local content=$3
    
    log_info "发送告警 [$level]: $title - $content"
    
    local message="【PortMaster $level】$title
时间: $TIMESTAMP
内容: $content"
    
    timeout 10 openclaw agent --agent portfolio-manager --message "$message" --deliver --reply-channel wecom > /dev/null 2>&1 &
}

#================================================================
# 1. 组合优化服务检查
#================================================================
check_optimizer() {
    log_info "检查组合优化服务..."
    
    optimizer_status="healthy"
    
    # 检查优化器配置
    if [ ! -f "$STATE_DIR/optimizer_config.json" ]; then
        optimizer_status="warning"
        log_warn "优化器配置文件不存在"
    fi
    
    echo "$optimizer_status"
}

#================================================================
# 2. 仓位管理检查
#================================================================
check_positions() {
    log_info "检查仓位管理..."
    
    positions_status="healthy"
    
    # 检查最新仓位更新时间
    if [ -f "$STATE_DIR/last_position_update.txt" ]; then
        last_update=$(cat "$STATE_DIR/last_position_update.txt" 2>/dev/null)
        hours_since=$(($(date +%s) - $(date -d "$last_update" +%s 2>/dev/null || echo 0) 2>/dev/null | awk '{print int($1/3600)}'))
        if [ "$hours_since" -gt 24 ]; then
            positions_status="warning"
            log_warn "仓位数据过时: ${hours_since}小时"
        fi
    fi
    
    echo "$positions_status"
}

#================================================================
# 3. 交易计划检查
#================================================================
check_trading_plan() {
    log_info "检查交易计划..."
    
    plan_status="healthy"
    
    # 检查交易时段
    current_hour=$(date +%H)
    if [ "$current_hour" -ge 9 ] && [ "$current_hour" -lt 15 ]; then
        # 交易时段，检查是否有最新计划
        if [ ! -f "$STATE_DIR/today_trades.json" ]; then
            plan_status="warning"
            log_warn "交易时段无交易计划"
        fi
    fi
    
    echo "$plan_status"
}

#================================================================
# 4. 再平衡检查
#================================================================
check_rebalance() {
    log_info "检查再平衡状态..."
    
    rebalance_status="healthy"
    
    # 检查偏差阈值
    if [ -f "$STATE_DIR/rebalance_threshold.txt" ]; then
        threshold=$(cat "$STATE_DIR/rebalance_threshold.txt" 2>/dev/null)
        if [ -n "$threshold" ] && [ "$threshold" -gt 20 ]; then
            rebalance_status="warning"
            log_warn "再平衡阈值过高: ${threshold}%"
        fi
    fi
    
    echo "$rebalance_status"
}

#================================================================
# 生成心跳报告
#================================================================
generate_report() {
    local optimizer_status=$1
    local positions_status=$2
    local plan_status=$3
    local rebalance_status=$4
    
    local overall_status="healthy"
    if [[ "$optimizer_status" == "error" ]]; then
        overall_status="critical"
    elif [[ "$positions_status" == "warning" ]] || [[ "$plan_status" == "warning" ]]; then
        overall_status="warning"
    fi
    
    cat > "$STATE_DIR/heartbeat_report.json" << EOF
{
  "timestamp": "$TIMESTAMP",
  "agent_id": "PM-001",
  "agent_name": "PortMaster",
  "status": "$overall_status",
  "optimizer_status": "$optimizer_status",
  "positions_status": "$positions_status",
  "plan_status": "$plan_status",
  "rebalance_status": "$rebalance_status"
}
EOF
    
    log_info "心跳报告已生成: $overall_status"
}

main() {
    log_info "========== PortMaster 心跳检查开始 =========="
    
    optimizer_status=$(check_optimizer)
    positions_status=$(check_positions)
    plan_status=$(check_trading_plan)
    rebalance_status=$(check_rebalance)
    
    generate_report "$optimizer_status" "$positions_status" "$plan_status" "$rebalance_status"
    
    log_info "========== PortMaster 心跳检查完成 =========="
}

main "$@"
