# Quick Start Guide - AppConfig Fetcher

## 🚀 Quick Usage

### In ECS Task (Recommended)
```bash
./fetch_appconfig.sh
```

### Locally with AWS Credentials
```bash
export AWS_ACCESS_KEY_ID="your-key"
export AWS_SECRET_ACCESS_KEY="your-secret"
export AWS_REGION="ap-south-1"
./fetch_appconfig.sh
```

### With Custom AppConfig Settings
```bash
export APPCONFIG_APPLICATION_ID="my-app"
export APPCONFIG_ENVIRONMENT="staging"
export APPCONFIG_CONFIGURATION_PROFILE="my-config"
./fetch_appconfig.sh
```

## 📋 What the Script Does

1. **Fetches AWS Credentials** from ECS task metadata endpoint or environment
2. **Validates Credentials** by calling AWS AppConfig API
3. **Retrieves Configuration** from the specified AppConfig profile
4. **Extracts** `upstreams.resourceMap` key
5. **Generates** `output.md` with formatted results

## 🔧 Prerequisites Checklist

- [ ] AWS CLI installed (`aws --version`)
- [ ] Running in ECS with task role OR AWS credentials set
- [ ] Task role has AppConfig permissions
- [ ] AppConfig application/environment/profile exists
- [ ] Optional: `jq` installed for better JSON parsing

## 📊 Output File

After running, check `output.md` for:
- ✅ Success/failure status
- 🔑 Credentials source (task metadata or environment)
- 📍 AWS region used
- 🎯 AppConfig details
- 📦 Extracted `upstreams.resourceMap` data
- ⏰ Timestamp

## ⚡ One-Liner Examples

### Run and view output
```bash
./fetch_appconfig.sh && cat output.md
```

### Run with logging
```bash
./fetch_appconfig.sh 2>&1 | tee appconfig_fetch.log
```

### Run in background
```bash
nohup ./fetch_appconfig.sh > appconfig.log 2>&1 &
```

## 🐛 Common Issues

| Issue | Solution |
|-------|----------|
| "ECS metadata not found" | Set AWS credentials in environment |
| "AWS CLI not found" | Install AWS CLI: `curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip" && unzip awscliv2.zip && sudo ./aws/install` |
| "Access denied" | Check IAM permissions for AppConfig |
| "Application not found" | Verify APPCONFIG_APPLICATION_ID value |

## 📖 More Information

See [README_APPCONFIG_SCRIPT.md](./README_APPCONFIG_SCRIPT.md) for detailed documentation.

## 🧪 Test Your Setup

```bash
# Check AWS CLI
aws --version

# Check credentials (should show your account)
aws sts get-caller-identity

# List AppConfig applications
aws appconfig list-applications --region ap-south-1

# Run the script
./fetch_appconfig.sh
```
