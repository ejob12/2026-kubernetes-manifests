# Optional helper script to run terraform (local)

set -e
cd "$(dirname "$0")/.."

terraform init
terraform apply -var="asg_name=${ASG_NAME}" -var="cluster_name=${EKS_CLUSTER}" -var="node_group_name=${EKS_NODEGROUP}"
