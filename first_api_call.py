import requests

response = requests.get("https://api.github.com/users/octocat", timeout=10)
response.raise_for_status()   # raises an error on 4xx/5xx responses

print("Status:", response.status_code)
data = response.json()        # parse JSON into a Python dict
print("Name:", data["name"])
print("Public repos:", data["public_repos"])
