### Install SessionManager Plugin on your laptop
```
https://docs.aws.amazon.com/systems-manager/latest/userguide/install-plugin-macos-overview.html
```
```
curl "https://s3.amazonaws.com/session-manager-downloads/plugin/latest/mac_arm64/session-manager-plugin.pkg" -o "session-manager-plugin.pkg"
```
```
sudo installer -pkg session-manager-plugin.pkg -target /

sudo ln -s /usr/local/sessionmanagerplugin/bin/session-manager-plugin /usr/local/bin/session-manager-plugin
```
```
rm -rf session-manager-plugin.pkg 
```

### Terraform Outputs
```
Outputs:

instance_ids = {
  "instance01" = "i-0dc8645c2ba4013ac"
  "instance02" = "i-039a8df4d71a26720"
  "instance03" = "i-063151766d16a25c1"
}
session_manager_commands = {
  "instance01" = "aws ssm start-session --target i-0dc8645c2ba4013ac"
  "instance02" = "aws ssm start-session --target i-039a8df4d71a26720"
  "instance03" = "aws ssm start-session --target i-063151766d16a25c1"
}
session_manager_role_arn = "arn:aws:iam::xxxxxxxxxxxx:role/frontend-session-manager-role"
vpc_endpoints = {
  "ec2_messages" = "vpce-064833fed7c58f7ba"
  "ssm" = "vpce-08e90114db5c3d06b"
  "ssm_messages" = "vpce-0988a2e3115b3a49b"
}
```

## To Connect to your private EC2 instances
### To connect to private instance 01
```
$ aws ssm start-session --target i-0dc8645c2ba4013ac

Starting session with SessionId: sai@hellocloud.io-7u95alc4od36lkd9hi7rk4xku4
$ ip addr
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
       valid_lft forever preferred_lft forever
    inet6 ::1/128 scope host noprefixroute 
       valid_lft forever preferred_lft forever
2: enX0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 9001 qdisc fq_codel state UP group default qlen 1000
    link/ether 02:80:94:4d:b5:01 brd ff:ff:ff:ff:ff:ff
    inet 10.0.253.25/24 metric 100 brd 10.0.253.255 scope global dynamic enX0
       valid_lft 2616sec preferred_lft 2616sec
    inet6 fe80::80:94ff:fe4d:b501/64 scope link 
       valid_lft forever preferred_lft forever
$ hostname
ip-10-0-253-25
```
### To connect to private instance 02
```
$ aws ssm start-session --target i-039a8df4d71a26720

Starting session with SessionId: sai@hellocloud.io-6fenrzlcba4qvag3ecg9gnipxi
$ 
$ 
$ ip addr
1: lo: <LOOPBACK,UP,LOWER_UP> mtu 65536 qdisc noqueue state UNKNOWN group default qlen 1000
    link/loopback 00:00:00:00:00:00 brd 00:00:00:00:00:00
    inet 127.0.0.1/8 scope host lo
       valid_lft forever preferred_lft forever
    inet6 ::1/128 scope host noprefixroute 
       valid_lft forever preferred_lft forever
2: enX0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 9001 qdisc fq_codel state UP group default qlen 1000
    link/ether 06:09:dc:b6:8b:27 brd ff:ff:ff:ff:ff:ff
    inet 10.0.254.248/24 metric 100 brd 10.0.254.255 scope global dynamic enX0
       valid_lft 2494sec preferred_lft 2494sec
    inet6 fe80::409:dcff:feb6:8b27/64 scope link 
       valid_lft forever preferred_lft forever

$ sudo snap list amazon-ssm-agent
Name              Version     Rev    Tracking         Publisher  Notes
amazon-ssm-agent  3.3.2299.0  11797  latest/stable/…  aws✓       classic
```

### SSM Agent installer files locations
* [How to install SSM Agent at launch](https://repost.aws/knowledge-center/install-ssm-agent-ec2-linux)
* On Ubuntu Server 16.04 LTS 64-bit (Snap), 18.04, 20.04, 22.04 LTS, 23.10, 24.04 LTS, 24.0, and 25.04, SSM Agent installer files, including agent binaries and config files, are stored in the following directory: `/snap/amazon-ssm-agent/current/`. 

* If you make changes to any configuration files in this directory, then you must copy these files from the `/snap directory to the /etc/amazon/ssm/ directory`. Log and library files haven't changed (/var/lib/amazon/ssm, /var/log/amazon/ssm).

* On Ubuntu Server 18.04, 20.04, 22.04 LTS, 23.10, 24.04 LTS, 24.0, and 25.04, we recommend you only use Snaps.

### How to Verify SSM Agent Availability from your laptop
* `aws s3 ls s3://amazon-ssm-ap-southeast-1/latest/ --region ap-southeast-1`
```
aws s3 ls s3://amazon-ssm-ap-southeast-1/latest/debian_amd64/ --region ap-southeast-1
2025-09-11 01:12:16       5701 amazon-ssm-agent.assert
2025-09-11 01:12:16   35994120 amazon-ssm-agent.deb
2015-12-24 03:07:07        243 amazon-ssm-agent.deb.2015-12-15T18_07_02.851Z
2025-09-11 01:12:16        595 amazon-ssm-agent.deb.sig
2025-09-11 01:12:15   29114368 amazon-ssm-agent.snap
2025-09-11 01:12:16       3123 install-deb.sh
2015-12-24 03:07:08        243 install-deb.sh.2015-12-15T18_07_06.816Z
2025-09-11 01:12:16       2050 install-snap.sh
2025-09-11 01:12:16   12012888 ssm-setup-cli
2025-09-11 01:12:16        595 ssm-setup-cli.sig
```

### Gateway endpoints for Amazon S3

* Gateway VPC endpoints provide reliable connectivity to Amazon S3 and DynamoDB without requiring an internet gateway or a NAT device for your VPC. Gateway endpoints do not use AWS PrivateLink, unlike other types of VPC endpoints.

* [Types of VPC endpoints for Amazon S3](https://docs.aws.amazon.com/AmazonS3/latest/userguide/privatelink-interface-endpoints.html#types-of-vpc-endpoints-for-s3)
    * Gateway endpoints for Amazon S3 (Not billed)
    * Interface endpoints for Amazon S3 (Billed)

* Gateway endpoints for Amazon S3
    * Use Route Table entries to redirect S3 traffic
    * Do NOT use AWS PrivateLink
    * NO Private Hosted Zones
    * Uses public S3 DNS names
    * Cost: Free

* Interface endpoints for Amazon S3
    * Use Private DNS (Private Hosted Zones) via Route53
    * Use AWS PrivateLink
    * Cost: Billed

* To explore further: [VPC Endpoint Strategy for Amazon S3](https://aws.amazon.com/blogs/architecture/choosing-your-vpc-endpoint-strategy-for-amazon-s3/)
