import os
import json
import boto3

print('Lambda init')

asg_client = boto3.client('autoscaling')
eks_client = boto3.client('eks')
cloudwatch = boto3.client('cloudwatch')

ASG_NAME = os.environ.get('ASG_NAME')
EKS_CLUSTER = os.environ.get('EKS_CLUSTER')
EKS_NODEGROUP = os.environ.get('EKS_NODEGROUP')
SCALE_INC = int(os.environ.get('SCALE_INC', '1'))


def parse_sns(event):
    # CloudWatch alarm SNS message contains details; return the AlarmName and NewStateValue
    try:
        for rec in event.get('Records', []):
            msg = json.loads(rec['Sns']['Message'])
            return msg
    except Exception as e:
        print('parse_sns error', e)
    return None


def scale_asg_increment(by=1):
    resp = asg_client.describe_auto_scaling_groups(AutoScalingGroupNames=[ASG_NAME])
    if not resp['AutoScalingGroups']:
        print("ASG not found:", ASG_NAME)
        return False
    ag = resp['AutoScalingGroups'][0]
    desired = ag.get('DesiredCapacity', 0)
    new = desired + by
    max_size = ag.get('MaxSize', new)
    if new > max_size:
        new = max_size
    if new == desired:
        print("No change (already at max)")
        return False
    asg_client.set_desired_capacity(AutoScalingGroupName=ASG_NAME, DesiredCapacity=new, HonorCooldown=False)
    print(f"Set desired capacity {desired} -> {new}")
    return True


def scale_managed_nodegroup(by=1):
    # Use EKS UpdateNodegroupConfig to set a new desiredSize on the scalingConfig
    try:
        resp = eks_client.describe_nodegroup(clusterName=EKS_CLUSTER, nodegroupName=EKS_NODEGROUP)
        config = resp['nodegroup'].get('scalingConfig', {})
        desired = config.get('desiredSize')
        min_size = config.get('minSize')
        max_size = config.get('maxSize')
        if desired is None:
            # If not set, pick min or 0
            desired = min_size if min_size is not None else 0
        new = desired + by
        if max_size is not None and new > max_size:
            new = max_size
        if new == desired:
            print('No change (already at max)')
            return False
        eks_client.update_nodegroup_config(
            clusterName=EKS_CLUSTER,
            nodegroupName=EKS_NODEGROUP,
            scalingConfig={
                'desiredSize': new,
            }
        )
        print(f"Updated managed nodegroup desired {desired} -> {new}")
        return True
    except Exception as e:
        print('scale_managed_nodegroup error', e)
        return False


def lambda_handler(event, context):
    print('Received event:', json.dumps(event))
    msg = parse_sns(event)
    # Basic guard: ensure this is an ALARM state
    try:
        new_state = msg.get('NewStateValue') if msg else None
        alarm_name = msg.get('AlarmName') if msg else None
        print(f'Alam: {alarm_name} state: {new_state}')
    except Exception:
        new_state = None

    if new_state != 'ALARM':
        print('Not an ALARM state, ignoring')
        return {'status': 'ignored', 'reason': 'not alarm'}

    # Decide action
    if ASG_NAME:
        ok = scale_asg_increment(by=SCALE_INC)
        return {'scaled': ok, 'method': 'asg', 'target': ASG_NAME}
    elif EKS_CLUSTER and EKS_NODEGROUP:
        ok = scale_managed_nodegroup(by=SCALE_INC)
        return {'scaled': ok, 'method': 'eks_managed', 'target': f'{EKS_CLUSTER}/{EKS_NODEGROUP}'}
    else:
        print('No ASG or EKS nodegroup configured')
        return {'status': 'no_target'}
