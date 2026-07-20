include {
  path = find_in_parent_folders()
}

terraform {
  source = "../../../../01-eks-cluster/autoscaling"
}

inputs = {
  aws_region                = "us-east-1"
  cluster_name              = "my-eks-cluster-dev"
  node_group_name           = ""                       # set if using managed nodegroup
  asg_name                  = "my-nodegroup-asg-dev"
  memory_metric_namespace   = "CWAgent"
  memory_metric_name        = "mem_used_percent"
  cpu_threshold             = 70
  memory_threshold          = 80
  period                    = 300
  evaluation_periods        = 2
  scale_increment           = 1
}
