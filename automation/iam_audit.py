import csv
from datetime import datetime, timezone
from pathlib import Path

import boto3

MAX_AGE_DAYS = 90

iam = boto3.client("iam")
today = datetime.now(timezone.utc)
results = []

users = iam.get_paginator("list_users")
keys = iam.get_paginator("list_access_keys")

for page in users.paginate():
    for user in page["Users"]:
        username = user["UserName"]

        for key_page in keys.paginate(UserName=username):
            for key in key_page["AccessKeyMetadata"]:
                age = (today - key["CreateDate"]).days

                results.append({
                    "Username": username,
                    "Key ID": key["AccessKeyId"],
                    "Age (days)": age,
                    "Status": key["Status"],
                    "Review": "Yes" if age > MAX_AGE_DAYS else "No"
                })

output = Path("automation/reports/iam_audit.csv")
output.parent.mkdir(parents=True, exist_ok=True)

with output.open("w", newline="", encoding="utf-8") as file:
    columns = ["Username", "Key ID", "Age (days)", "Status", "Review"]
    writer = csv.DictWriter(file, fieldnames=columns)
    writer.writeheader()
    writer.writerows(results)

print(f"Scanned {len(results)} IAM access keys.")
print(f"Keys requiring review: {sum(r['Review'] == 'Yes' for r in results)}")
print(f"Report saved to: {output}")
