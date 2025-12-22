resource "aws_launch_template" "app_lt" {
  name_prefix   = "taskmaster-app-lt-"
  image_id      = var.ami_id
  instance_type = var.instance_type
  key_name      = var.key_pair_name

  vpc_security_group_ids = [
    aws_security_group.app_sg.id
  ]

  user_data = base64encode(<<-EOF
#!/bin/bash
yum update -y

amazon-linux-extras install docker -y
systemctl start docker
systemctl enable docker
usermod -aG docker ec2-user

curl -L "https://github.com/docker/compose/releases/download/1.29.2/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

yum install git -y

cd /home/ec2-user
git clone https://github.com/Marlonftc/Test.git
chown -R ec2-user:ec2-user Test

cd Test
docker-compose up -d
EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "taskmaster-app"
    }
  }
}
