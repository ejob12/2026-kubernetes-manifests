output "sns_topic_arn" {
  value = aws_sns_topic.scale_topic.arn
}

output "lambda_function_name" {
  value = aws_lambda_function.scaler.function_name
}

output "cpu_alarm_name" {
  value = aws_cloudwatch_metric_alarm.cpu_alarm.alarm_name
}

output "memory_alarm_name" {
  value = aws_cloudwatch_metric_alarm.memory_alarm.alarm_name
}

output "composite_alarm_name" {
  value = aws_cloudwatch_composite_alarm.composite_scale_alarm.alarm_name
}
