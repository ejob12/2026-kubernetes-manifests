terraform {
  required_version = ">= 1.0.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 4.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = ">= 2.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

resource "aws_sns_topic" "scale_topic" {
  name = "eks-nodegroup-scale-topic-${var.cluster_name}-${var.asg_name}"
}

resource "aws_iam_role" "lambda_role" {
  name = "eks-nodegroup-scaler-lambda-role-${var.cluster_name}-${var.asg_name}"
  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Action = "sts:AssumeRole",
        Effect = "Allow",
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "lambda_policy" {
  name = "eks-nodegroup-scaler-policy-${var.cluster_name}-${var.asg_name}"
  role = aws_iam_role.lambda_role.id
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect = "Allow",
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ],
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow",
        Action = [
          "autoscaling:DescribeAutoScalingGroups",
          "autoscaling:SetDesiredCapacity",
          "autoscaling:UpdateAutoScalingGroup"
        ],
        Resource = "*"
      },
      {
        Effect = "Allow",
        Action = [
          "eks:DescribeNodegroup",
          "eks:UpdateNodegroupConfig"
        ],
        Resource = "*"
      },
      {
        Effect = "Allow",
        Action = [
          "cloudwatch:GetMetricData",
          "cloudwatch:GetMetricStatistics",
          "cloudwatch:ListMetrics"
        ],
        Resource = "*"
      },
      {
        Effect = "Allow",
        Action = ["sns:Publish"],
        Resource = "*"
      }
    ]
  })
}

resource "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/lambda"
  output_path = "${path.module}/lambda.zip"
}

resource "aws_lambda_function" "scaler" {
  filename         = archive_file.lambda_zip.output_path
  function_name    = "eks-nodegroup-scaler-${var.cluster_name}-${var.asg_name}"
  role             = aws_iam_role.lambda_role.arn
  handler          = "scale_nodegroup.lambda_handler"
  runtime          = "python3.11"
  source_code_hash = filebase64sha256(archive_file.lambda_zip.output_path)
  timeout          = 60
  environment {
    variables = {
      ASG_NAME      = var.asg_name
      EKS_CLUSTER   = var.cluster_name
      EKS_NODEGROUP = var.node_group_name
      SCALE_INC     = tostring(var.scale_increment)
    }
  }
}

resource "aws_lambda_permission" "allow_sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.scaler.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.scale_topic.arn
}

resource "aws_sns_topic_subscription" "lambda_sub" {
  topic_arn = aws_sns_topic.scale_topic.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.scaler.arn
}

resource "aws_cloudwatch_metric_alarm" "cpu_alarm" {
  alarm_name          = "eks-nodegroup-cpu-alarm-${var.cluster_name}-${var.asg_name}"
  alarm_description   = "CPU >= ${var.cpu_threshold}% on ASG ${var.asg_name}"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = var.evaluation_periods
  period              = var.period
  threshold           = var.cpu_threshold
  namespace           = "AWS/EC2"
  metric_name         = "CPUUtilization"
  statistic           = "Average"
  dimensions = {
    AutoScalingGroupName = var.asg_name
  }
  alarm_actions = [aws_sns_topic.scale_topic.arn]
}

resource "aws_cloudwatch_metric_alarm" "memory_alarm" {
  alarm_name          = "eks-nodegroup-memory-alarm-${var.cluster_name}-${var.asg_name}"
  alarm_description   = "Memory >= ${var.memory_threshold}% on ASG ${var.asg_name} (custom metric)"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = var.evaluation_periods
  period              = var.period
  threshold           = var.memory_threshold
  namespace           = var.memory_metric_namespace
  metric_name         = var.memory_metric_name
  statistic           = "Average"
  dimensions = {
    AutoScalingGroupName = var.asg_name
  }
  alarm_actions = [aws_sns_topic.scale_topic.arn]
}

resource "aws_cloudwatch_composite_alarm" "composite_scale_alarm" {
  alarm_name = "eks-nodegroup-scale-composite-${var.cluster_name}-${var.asg_name}"
  alarm_rule = "ALARM(${aws_cloudwatch_metric_alarm.cpu_alarm.alarm_name}) AND ALARM(${aws_cloudwatch_metric_alarm.memory_alarm.alarm_name})"
  actions_enabled = true
  alarm_actions = [aws_sns_topic.scale_topic.arn]
}
