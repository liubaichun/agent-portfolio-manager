# 启动流程

## 启动前检查清单
### 1. 环境检查
```bash
检查优化库
python -c "import cvxpy, pypfopt; print('Optimization libraries OK')"

检查风险参数
if [ ! -f "/config/risk_constraints.json" ]; then
    echo "风险参数文件缺失"
    exit 1
fi
```

### 2. 数据依赖检查
```python
检查信号数据
conn = duckdb.connect('/data/quant.db')
signal_count = conn.execute("SELECT COUNT(*) FROM alpha_signals WHERE date = CURRENT_DATE").fetchone()[0]
conn.close()
if signal_count == 0:
    print("警告: 今日无信号数据")
```

### 3. 模型检查
```python
检查优化模型
model_files = [
    '/models/optimization_model.pkl',
    '/config/risk_constraints.json',
    '/config/portfolio_preferences.json'
]
for file in model_files:
    if not os.path.exists(file):
        initialize_default_config(file)
```

## 初始化流程
### 阶段一：基础初始化
1. 加载风险约束配置
2. 加载投资者偏好设置
3. 初始化优化引擎
4. 验证所有依赖项

### 阶段二：数据准备
1. 读取最新的Alpha信号
2. 获取历史收益数据
3. 计算协方差矩阵
4. 估算交易成本

### 阶段三：服务启动
1. 启动优化服务
2. 注册信号监听器
3. 启动实时监控
4. 企业微信发布就绪状态

## 就绪通知格式
```json
{
    "event": "agent_started",
    "agent_id": "PM-001",
    "agent_name": "PortMaster",
    "timestamp": "2024-01-01 08:00:00",
    "status": "ready",
    "optimization_engine": {
        "type": "Mean-Variance",
        "status": "operational",
        "constraints_loaded": 8,
        "last_calibrated": "2024-01-01 07:30:00"
    },
    "portfolio_status": {
        "current_positions": 15,
        "total_value": 1000000,
        "cash_ratio": 0.15,
        "risk_exposure": 0.72
    },
    "next_scheduled_task": "daily_rebalancing_09:00"
}
```

## 启动失败处理
### 常见错误及处理
1. **优化器初始化失败**: 使用简化优化器
2. **风险参数缺失**: 使用默认参数，企业微信告警
3. **信号数据缺失**: 等待Quant生成，超时使用历史
4. **内存不足**: 减少优化变量，企业微信告警

### 应急方案
- 主优化器失效，使用备用优化器
- 无最新信号，使用历史平均信号
- 参数异常，使用保守默认值
- 进程崩溃，System Operator重启并企业微信通知
