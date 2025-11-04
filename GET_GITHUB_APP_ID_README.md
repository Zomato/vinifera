# GitHub App ID Extraction Script

## Overview

The `get_github_app_id.sh` script retrieves AWS credentials from ECS task metadata and extracts the GitHub App ID from AWS AppConfig, outputting the results to an `output.md` file.

## Features

- ✅ Automatically detects ECS environment and retrieves credentials from task metadata
- ✅ Falls back to default AWS credentials if not in ECS
- ✅ Lists all AWS AppConfig applications
- ✅ Searches through all applications, environments, and configuration profiles
- ✅ Supports multiple key name patterns for GitHub App ID
- ✅ Uses `jq` for JSON parsing when available, falls back to `grep` otherwise
- ✅ Generates a detailed markdown report with execution details
- ✅ Color-coded console output for better readability

## Prerequisites

### Required
- **AWS CLI**: Must be installed and configured
  ```bash
  # Install on Amazon Linux/RHEL/CentOS
  sudo yum install aws-cli

  # Install on Ubuntu/Debian
  sudo apt-get install awscli

  # Install on macOS
  brew install awscli
  ```

### Optional
- **jq**: JSON processor for better parsing (highly recommended)
  ```bash
  # Install on Amazon Linux/RHEL/CentOS
  sudo yum install jq

  # Install on Ubuntu/Debian
  sudo apt-get install jq

  # Install on macOS
  brew install jq
  ```

## Usage

### Basic Usage

```bash
# Make the script executable (if not already)
chmod +x get_github_app_id.sh

# Run the script
./get_github_app_id.sh
```

### Running in ECS

When running inside an ECS task, the script will automatically:
1. Detect the ECS environment using `ECS_CONTAINER_METADATA_URI_V4` or `ECS_CONTAINER_METADATA_URI`
2. Retrieve temporary AWS credentials from the task metadata endpoint
3. Use those credentials to access AppConfig

### Running Locally

When running locally, the script will use your default AWS credentials from:
- Environment variables (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`)
- AWS credentials file (`~/.aws/credentials`)
- IAM role (if running on EC2)

## Output

The script generates an `output.md` file with the following sections:

### Example Success Output
```markdown
# GitHub App ID Extraction Report

## Execution Details
- **Date**: Mon Nov 4 06:30:00 UTC 2025
- **User**: ec2-user
- **Host**: ip-10-0-1-100

## AWS Environment
- **Region**: us-east-1
- **Account**: 123456789012

## Results

### ✅ GitHub App ID Found

```
123456
```

**Status**: Successfully extracted from AWS AppConfig
```

### Example Failure Output
```markdown
# GitHub App ID Extraction Report

## Results

### ❌ GitHub App ID Not Found

**Status**: Unable to find GitHub App ID in any AppConfig configuration

**Possible reasons**:
- No AppConfig applications configured
- GitHub App ID not stored in AppConfig
- Insufficient permissions to access AppConfig
- Key name different from expected patterns

**Recommendations**:
1. Verify AppConfig applications exist
2. Check IAM permissions
3. Verify the key name used for GitHub App ID
```

## GitHub App ID Key Patterns

The script searches for the following key name patterns in AppConfig:
- `github_app_id`
- `githubAppId`
- `GITHUB_APP_ID`
- `github.app_id`
- `github.appId`
- `app_id`
- `appId`

## AWS Permissions Required

The script requires the following IAM permissions:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "appconfig:ListApplications",
        "appconfig:ListEnvironments",
        "appconfig:ListConfigurationProfiles",
        "appconfig:GetConfiguration"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "sts:GetCallerIdentity"
      ],
      "Resource": "*"
    }
  ]
}
```

## Troubleshooting

### AWS CLI Not Found
```bash
# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

### Permission Denied Error
```bash
# Make script executable
chmod +x get_github_app_id.sh
```

### AWS Credentials Not Working
```bash
# Test AWS credentials
aws sts get-caller-identity

# Configure AWS CLI
aws configure
```

### No AppConfig Applications Found
```bash
# Manually list applications
aws appconfig list-applications

# Check if you're in the correct region
aws configure get region

# Try specifying region explicitly
AWS_REGION=us-east-1 ./get_github_app_id.sh
```

### GitHub App ID Not Found
1. Verify the key name in your AppConfig matches one of the supported patterns
2. Check if the configuration is in the correct environment
3. Verify the configuration profile contains the GitHub App ID
4. Try manually retrieving the configuration:
   ```bash
   aws appconfig get-configuration \
     --application <app-id> \
     --environment <env-id> \
     --configuration <config-profile-id> \
     --client-id test \
     /tmp/config.json
   cat /tmp/config.json
   ```

## ECS Task Metadata Endpoints

The script supports both ECS task metadata endpoint versions:

- **Version 4**: `$ECS_CONTAINER_METADATA_URI_V4` (recommended)
- **Version 3**: `$ECS_CONTAINER_METADATA_URI` (fallback)

## Script Flow

```
1. Check AWS CLI installation
2. Check jq installation (optional)
3. Detect ECS environment
   ├─ If in ECS: Retrieve credentials from task metadata
   └─ If not in ECS: Use default AWS credentials
4. List all AppConfig applications
5. For each application:
   ├─ Get all environments
   ├─ Get all configuration profiles
   └─ For each environment + profile combination:
       ├─ Retrieve configuration
       └─ Search for GitHub App ID
6. Extract GitHub App ID (if found)
7. Generate output.md report
8. Display results
```

## Advanced Usage

### Custom Output File
```bash
# Modify the OUTPUT_FILE variable in the script
OUTPUT_FILE="custom_output.md" ./get_github_app_id.sh
```

### Debugging
```bash
# Enable bash debugging
bash -x get_github_app_id.sh
```

### Specific Region
```bash
# Set AWS region before running
export AWS_REGION=us-west-2
./get_github_app_id.sh
```

## Integration with CI/CD

### GitHub Actions Example
```yaml
- name: Extract GitHub App ID
  run: |
    chmod +x get_github_app_id.sh
    ./get_github_app_id.sh
    cat output.md
```

### GitLab CI Example
```yaml
extract_github_app_id:
  script:
    - chmod +x get_github_app_id.sh
    - ./get_github_app_id.sh
    - cat output.md
  artifacts:
    paths:
      - output.md
```

### Jenkins Example
```groovy
stage('Extract GitHub App ID') {
  steps {
    sh 'chmod +x get_github_app_id.sh'
    sh './get_github_app_id.sh'
    archiveArtifacts artifacts: 'output.md'
  }
}
```

## Security Considerations

- ✅ Credentials are retrieved securely from ECS task metadata
- ✅ Credentials are stored only in environment variables (not written to disk)
- ✅ Output file can be added to `.gitignore` to prevent accidental commits
- ✅ Supports AWS IAM roles for secure access without hardcoded credentials

### Recommended .gitignore Entry
```
# Ignore GitHub App ID extraction output
output.md
```

## Support

For issues or questions:
1. Check the troubleshooting section above
2. Review AWS CloudWatch logs if running in ECS
3. Verify IAM permissions
4. Check AWS AppConfig console for configuration data

## Version

- **Version**: 1.0
- **Last Updated**: November 2025
- **Compatibility**: Works with AWS CLI v1 and v2
