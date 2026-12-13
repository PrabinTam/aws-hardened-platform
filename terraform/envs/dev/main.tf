locals {
  name = "${var.project}-${var.environment}"

  tags = {
    Project     = var.project
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# -----------------------------------------------------------------------------
# What the servers run. deploy_app = false: stock Red Hat AMI + placeholder.
<<<<<<< HEAD
# deploy_app = true: our STIG-hardened AMI + the app container at app_image_tag.
=======
# deploy_app = true: our Packer-built AMI + the app container at app_image_tag.
>>>>>>> 9b0f697 (Step 2: app, base AMI, VPC endpoints)
# -----------------------------------------------------------------------------
data "aws_ami" "redhat" {
  most_recent = true
  owners      = ["309956199498"] # Red Hat

  filter {
    name   = "name"
    values = ["RHEL-9.*_HVM-*-x86_64-*-Hourly2-GP3"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

<<<<<<< HEAD
# Newest STIG-hardened AMI built by the image pipeline. Only AMIs that passed
# the OpenSCAP score gate exist, because a failing build creates no AMI.
=======
# Newest AMI built by the image pipeline. Only looked up once the app is on,
# because before the first Packer build there is nothing to find.
>>>>>>> 9b0f697 (Step 2: app, base AMI, VPC endpoints)
data "aws_ami" "base" {
  count = var.deploy_app ? 1 : 0

  most_recent = true
  owners      = ["self"]

  filter {
    name   = "name"
<<<<<<< HEAD
    values = ["${var.project}-stig-*"]
=======
    values = ["${var.project}-base-*"]
>>>>>>> 9b0f697 (Step 2: app, base AMI, VPC endpoints)
  }
}

data "aws_ecr_repository" "app" {
  name = "${var.project}-webapp"
}

locals {
  ami_id = var.deploy_app ? data.aws_ami.base[0].id : data.aws_ami.redhat.id

  user_data = var.deploy_app ? templatefile("${path.module}/user-data/webapp.sh.tftpl", {
    image = "${data.aws_ecr_repository.app.repository_url}:${var.app_image_tag}"
  }) : file("${path.module}/user-data/placeholder.sh")
}

module "network" {
  source = "../../modules/network"

  name     = local.name
  region   = var.region
  cidr     = var.vpc_cidr
  az_count = 2
}

module "compute" {
  source = "../../modules/compute"

  name               = local.name
  vpc_id             = module.network.vpc_id
  vpc_cidr           = module.network.vpc_cidr
  s3_prefix_list_id  = module.network.s3_prefix_list_id
  public_subnet_ids  = module.network.public_subnet_ids
  private_subnet_ids = module.network.private_subnet_ids
  ami_id             = local.ami_id
  workload_role_name = "${var.project}-workload-${var.environment}"
  instance_type      = var.instance_type
  desired_capacity   = var.desired_capacity
  user_data          = local.user_data
  tags               = local.tags
}
