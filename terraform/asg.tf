####################################
# Auto Scaling Group
####################################
resource "aws_autoscaling_group" "app_asg" {
  name                      = "taskmaster-app-asg"
  max_size                  = 3
  min_size                  = 2
  desired_capacity          = 2
  health_check_type         = "ELB"
  health_check_grace_period = 300

  vpc_zone_identifier = aws_subnet.public_subnets[*].id

  launch_template {
    id      = aws_launch_template.app_lt.id
    version = "$Latest"
  }

  target_group_arns = [
    aws_lb_target_group.app_tg.arn
  ]

  tag {
    key                 = "Name"
    value               = "taskmaster-app"
    propagate_at_launch = true
  }
}
