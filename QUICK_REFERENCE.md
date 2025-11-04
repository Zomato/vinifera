# Quick Reference: get_github_app_id.sh

## TL;DR

```bash
# Run the script
./get_github_app_id.sh

# View output
cat output.md
```

## What It Does

1. Gets AWS credentials from ECS task metadata (or uses default)
2. Lists all AWS AppConfig applications
3. Searches for GitHub App ID in configurations
4. Outputs results to `output.md`

## Prerequisites

- AWS CLI installed
- jq (optional, recommended)
- AWS credentials configured or ECS IAM role

## AWS Permissions Needed

```json
{
  "Effect": "Allow",
  "Action": [
    "appconfig:ListApplications",
    "appconfig:ListEnvironments",
    "appconfig:ListConfigurationProfiles",
    "appconfig:GetConfiguration"
  ],
  "Resource": "*"
}
```

## Supported Key Names

The script looks for these keys in AppConfig:
- `github_app_id`
- `githubAppId`
- `GITHUB_APP_ID`
- `github.app_id`
- `app_id` / `appId`

## Quick Troubleshooting

| Problem | Solution |
|---------|----------|
| `aws: command not found` | Install AWS CLI: `yum install aws-cli` |
| Permission denied | `chmod +x get_github_app_id.sh` |
| Access denied | Add AppConfig IAM permissions |
| Not found | Check key name in AppConfig |

## Environment Variables

```bash
# For ECS (automatic)
ECS_CONTAINER_METADATA_URI_V4
ECS_CONTAINER_METADATA_URI
AWS_CONTAINER_CREDENTIALS_RELATIVE_URI

# For local (manual)
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
AWS_DEFAULT_REGION
```

## Output File Location

`output.md` (automatically created in current directory)

## Documentation Files

- `GET_GITHUB_APP_ID_README.md` - Full documentation
- `USAGE_EXAMPLES.md` - Detailed examples
- `IMPLEMENTATION_SUMMARY.md` - Technical details
- `QUICK_REFERENCE.md` - This file

## Common Commands

```bash
# Check AWS access
aws sts get-caller-identity

# List AppConfig apps
aws appconfig list-applications

# Debug mode
bash -x get_github_app_id.sh

# Check syntax
bash -n get_github_app_id.sh
```

## One-Liner Install & Run

```bash
curl -O https://your-repo/get_github_app_id.sh && \
chmod +x get_github_app_id.sh && \
./get_github_app_id.sh
```

---

For detailed information, see `GET_GITHUB_APP_ID_README.md`
