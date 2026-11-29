# MyInsurance – Infrastructure

Infrastructure-as-code for the MyInsurance example project. The repository contains
[Terraform](https://developer.hashicorp.com/terraform) configurations that provision the AWS
resources for each application component and each deployment stage (`dev`, `int`, `prod`).

> **Status:** Only the `damageCase` component is implemented so far (an S3 bucket per stage).
> The other component folders contain empty placeholder `main.tf` files.

## Repository structure

Each component has one folder with one sub-folder per stage. Every stage is a separate
Terraform root module with its own remote state.

```
MyInsurance/
├── androidApp/           # placeholder (empty main.tf per stage)
├── customerManagement/   # placeholder
├── CustomerRegistration/ # placeholder
├── damageCase/           # implemented: S3 bucket module
│   ├── dev/main.tf
│   ├── int/main.tf
│   └── prod/main.tf
├── iosApp/               # placeholder
├── riskAssessment/       # placeholder
├── .gitignore
└── README.md
```

Each stage folder contains:

- a `terraform` block with an **S3 remote backend** (state locking via DynamoDB, encryption enabled), and
- a module call to `s3-bucket` from the shared module repository
  (`github.com/larswillrich/terraforf-modules-example//s3-bucket`).

## Prerequisites

- Terraform CLI (no version is pinned in the repository; a current 1.x release is recommended).
- AWS CLI with credentials for the target account. Configure them with `aws configure` or a named
  profile / environment variables. The credentials are never stored in this repository.
- Read/write access to the state bucket `terraform-state-lars-willrich` and the lock table
  `terraform-state-locks` in region `eu-central-1`.
- Git access to the GitHub module repository referenced in `main.tf`.

## Usage

Run Terraform from the folder of the component and stage you want to change:

```bash
cd damageCase/dev     # or int / prod
terraform init        # downloads providers and modules, configures the S3 backend
terraform plan        # review the changes first
terraform apply       # apply after reviewing the plan
```

Always run `plan` before `apply` and review the output, especially for `prod`.

## Configuration

Configuration lives in the `main.tf` files of each stage. There are no variable files or
secrets in the repository.

| Setting | Where | Purpose |
| --- | --- | --- |
| `backend "s3" { bucket, key, region }` | `terraform` block | Location of the remote state file |
| `dynamodb_table` | `terraform` block | Lock table preventing concurrent applies |
| `encrypt = true` | `terraform` block | Server-side encryption of the state file |
| `organization`, `organizationUnit`, `account`, `stage` | `module "s3-bucket"` block | Inputs for the shared S3 module |

AWS credentials are read from the standard AWS CLI/SDK sources (profile, environment variables
or SSO). Do not add credentials, `*.tfvars` files with secrets, or state files to version control;
`.gitignore` excludes them.

## Known issues

These points were found during a review and are intentionally **not changed** yet, because changing
them can make Terraform plan to replace or create resources:

- `damageCase/int/main.tf` uses the state key `larswillrich/myInsuranceExample/terraform.tfstate`.
  This is the key that `dev` used before the per-stage keys were introduced. Check which state
  is actually deployed for `int` before changing it.
- `damageCase/int/main.tf` and `damageCase/prod/main.tf` both set `account = "myinsurance-dev"`.
  For `prod` this looks like a copy-paste error (the state key says `myinsurance-prod`).
- The module source contains `terraforf-modules-example`, which may be a typo of
  `terraform-modules-example`. Verify the repository name before changing it.

## Legacy notes

Earlier versions of this README listed a Terragrunt install (v0.23.31) and `terragrunt apply`.
No `terragrunt.hcl` exists in the repository, so the current configuration is plain Terraform.

## License

No license file is included. All rights are reserved by the author unless a license is added.
