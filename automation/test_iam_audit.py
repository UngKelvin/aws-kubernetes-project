from datetime import datetime, timedelta, timezone

today = datetime.now(timezone.utc)

test_keys = [
    {"user": "developer01", "created": today - timedelta(days=25)},
    {"user": "automation01", "created": today - timedelta(days=120)},
    {"user": "admin02", "created": today - timedelta(days=200)}
]

for key in test_keys:
    age = (today - key["created"]).days
    review = "Yes" if age > 90 else "No"

    print(f"{key['user']}: {age} days old | Review: {review}")
