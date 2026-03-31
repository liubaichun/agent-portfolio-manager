# 心跳配置

## 心跳任务定义
- **任务名称**: 组合管理健康检查
- **执行频率**: 每15分钟一次
- **检查时间**: 交易时间（09:30-15:00）
- **超时时间**: 5分钟

## 健康检查项

### 1. 优化引擎检查
```python
检查优化器状态
if not optimization_engine.is_ready():
    restart_optimization_engine()
```

### 2. 信号时效性检查
```python
检查信号新鲜度
latest_signal_time = get_latest_signal_time()
if (datetime.now() - latest_signal_time).seconds > 3600:
    request_new_signals()
```

### 3. 约束合规检查
```python
检查当前持仓是否符合约束
if not check_portfolio_constraints(current_holdings):
    trigger_rebalancing()
```

### 4. 模型性能检查
```python
检查优化结果质量
optimization_results = get_recent_optimizations()
if optimization_results['success_rate'] < 0.9:
    calibrate_optimization_model()
```

## 心跳报告格式
```json
{
    "timestamp": "2024-01-01 10:00:00",
    "agent_id": "PM-001",
    "agent_name": "PortMaster",
    "status": "monitoring",
    "metrics": {
        "portfolio_value": 1000000,
        "current_drawdown": -0.023,
        "max_drawdown": -0.045,
        "daily_pnl": 12500,
        "optimization_success_rate": 0.95
    },
    "constraints": {
        "single_stock_limit": 0.08,
        "industry_limit": 0.2,
        "max_drawdown_limit": 0.15,
        "current_exposure": 0.85
    },
    "alerts": []
}
```

## 异常处理流程
1. **优化失败**: 记录错误，使用备用简化模型
2. **信号缺失**: 使用昨日信号，降低仓位
3. **约束违规**: 立即触发再平衡
4. **引擎崩溃**: 重启优化引擎，企业微信告警
