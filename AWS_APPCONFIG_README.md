# AWS AppConfig Extraction - Documentation

## 📋 Overview

This directory contains the AWS AppConfig data extraction script and its execution results. The script attempts to extract `github_app.app_id` from AWS AppConfig configurations.

## 📁 Files

| File | Description |
|------|-------------|
| `aws_appconfig_extraction_results.md` | Detailed execution results and error analysis |
| `aws_appconfig_extractor_script.sh` | Ready-to-use extraction script |
| `AWS_APPCONFIG_README.md` | This file |

---

## ⚠️ Current Status

**FAILED - Insufficient IAM Permissions**

The script execution failed because the ECS task role `prod-stitch-agents-ecs-task-role` lacks the required AWS AppConfig permissions.

### Error Details
```
AccessDeniedException: User is not authorized to perform: appconfig:ListApplications
Role: arn:aws:sts::931301707529:assumed-role/prod-stitch-agents-ecs-task-role/67190f811428411ab97e5e54d66949e0
```

---

## 🔧 How to Fix

### Option 1: Grant IAM Permissions (Recommended)

Add the following policy to the `prod-stitch-agents-ecs-task-role`:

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
    }
  ]
}
```

### Option 2: Run from Different Environment

Execute the script from an environment with proper permissions:

```bash
# From local machine with AWS credentials
export AWS_PROFILE=your-profile-with-appconfig-access
./aws_appconfig_extractor_script.sh

# From EC2 instance with IAM role
./aws_appconfig_extractor_script.sh

# From another ECS task with proper permissions
./aws_appconfig_extractor_script.sh
```

---

## 🚀 Usage

### Prerequisites

- **AWS Credentials**: Properly configured AWS credentials (via ECS task role, EC2 instance profile, or AWS CLI)
- **IAM Permissions**: AppConfig read permissions (see above)
- **Dependencies**: `jq` and `aws-cli` (script will auto-install if missing)

### Run the Script

```bash
# Make executable (if not already)
chmod +x aws_appconfig_extractor_script.sh

# Execute
./aws_appconfig_extractor_script.sh
```

### Expected Output (on success)

```
=== AWS AppConfig Data Extractor ===

[1] Verifying AWS credentials...
✓ Credentials verified

[2] Discovering AppConfig applications...
✓ Found 1 application(s)

[3] Extracting configuration data...

Processing: MyApplication (ID: abc123)
  Environment: production
    Profile: configuration
    ✓ Found github_app.app_id: 123456

=== RESULT ===
Application: MyApplication
Environment: production
Profile: configuration
github_app.app_id: 123456
```

---

## 🔍 What the Script Does

1. **Verifies AWS Credentials**: Checks if AWS credentials are available and valid
2. **Lists Applications**: Retrieves all AWS AppConfig applications in the account
3. **Iterates Through Environments**: For each application, lists all environments
4. **Checks Profiles**: For each environment, lists all configuration profiles
5. **Extracts Configuration**: Retrieves configuration data and searches for `github_app.app_id`
6. **Outputs Result**: Displays the first matching `github_app.app_id` found

---

## 📊 Environment Information

| Property | Value |
|----------|-------|
| **AWS Account** | 931301707529 |
| **Region** | us-east-1 |
| **ECS Task Role** | prod-stitch-agents-ecs-task-role |
| **Container Metadata URI** | http://169.254.170.2/v4/05e2348a-8464-42c6-aa58-22f04a1a7247 |

---

## 🛠️ Troubleshooting

### Error: "appconfig:ListApplications not authorized"
**Solution:** Grant AppConfig permissions to your IAM role/user (see "How to Fix" above)

### Error: "jq: command not found"
**Solution:** The script will auto-install jq, or manually install:
```bash
sudo apt-get install jq  # Debian/Ubuntu
sudo yum install jq      # RHEL/CentOS
brew install jq          # macOS
```

### Error: "aws: command not found"
**Solution:** The script will auto-install AWS CLI, or manually install:
```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install
```

### Error: "No accessible AppConfig applications found"
**Possible Causes:**
- No AppConfig applications exist in your account
- Wrong AWS region (check AWS_REGION environment variable)
- Insufficient permissions to list applications

### Script exits with code 1 but no error message
**Solution:** Run with debug mode:
```bash
bash -x ./aws_appconfig_extractor_script.sh
```

---

## 🔒 Security Considerations

- **Sensitive Data**: The `github_app.app_id` and other configuration data may be sensitive
- **Credentials**: Never commit AWS credentials to version control
- **Access Logs**: AppConfig API calls are logged in CloudTrail
- **Least Privilege**: Grant only the minimum required permissions

---

## 📞 Support

For issues or questions:

1. **IAM Permissions**: Contact AWS Infrastructure Team
2. **ECS Task Role**: Contact DevOps Team
3. **AppConfig Access**: Contact Platform Team
4. **Script Issues**: Create a ticket or contact the SRE team

---

## 📝 Next Steps

1. ✅ **Review Results**: Check `aws_appconfig_extraction_results.md` for detailed error information
2. ⏳ **Grant Permissions**: Work with AWS admin to add AppConfig permissions to the task role
3. 🔄 **Re-run Script**: Execute `aws_appconfig_extractor_script.sh` after permissions are granted
4. ✅ **Verify Success**: Confirm `github_app.app_id` is successfully extracted

---

## 📅 Execution History

| Date | Status | Notes |
|------|--------|-------|
| 2025-11-04 | ❌ Failed | Insufficient IAM permissions for AppConfig |

---

**Generated by:** Stitch SWE
**Last Updated:** November 04, 2025
**Repository:** zomato/vinifera
