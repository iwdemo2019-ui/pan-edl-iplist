# pan-edl-iplist

Sample public GitHub repo for hosting an IP list used as a Palo Alto Networks
[External Dynamic List (EDL)](https://docs.paloaltonetworks.com/network-security/security-policy/administration/objects/external-dynamic-lists).

## How PAN-OS reads it

In PAN-OS, create an EDL object (Objects > External Dynamic Lists) pointing at the
raw file URL:

```
https://raw.githubusercontent.com/iwdemo2019-ui/pan-edl-iplist/master/ip-list.txt
```

Set the list type to **IP List**, pick a refresh interval (e.g. hourly), and PAN-OS
will poll that URL on its own — no webhook or notification needed after you push
an update.

## File format

One entry per line, no comments, no blank lines at the start/end other than a
trailing newline. Each line can be a single IP or a CIDR range:

```
198.51.100.10
198.51.100.0/24
203.0.113.25
```

(The sample file uses RFC 5737 documentation ranges — replace with your real
entries.)

## Updating the file via API

### curl + GitHub Contents API

The Contents API needs the current file's blob SHA to update it, so it's a
get-then-put:

```bash
OWNER="iwdemo2019-ui"
REPO="pan-edl-iplist"
FILE="ip-list.txt"
TOKEN="<github-personal-access-token-with-repo-scope>"

SHA=$(curl -s -H "Authorization: Bearer $TOKEN" \
  "https://api.github.com/repos/$OWNER/$REPO/contents/$FILE" | jq -r .sha)

CONTENT_B64=$(base64 -w0 new-ip-list.txt)

curl -s -X PUT \
  -H "Authorization: Bearer $TOKEN" \
  -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/$OWNER/$REPO/contents/$FILE" \
  -d "{\"message\":\"Update IP list\",\"content\":\"$CONTENT_B64\",\"sha\":\"$SHA\"}"
```

### PowerShell (Windows)

Use [`update-ip-list.ps1`](update-ip-list.ps1):

```powershell
$env:GITHUB_TOKEN = "github_pat_xxxx"

# from a local file
.\update-ip-list.ps1 -LocalFile .\new-ip-list.txt

# or inline, no file needed
.\update-ip-list.ps1 -Lines "198.51.100.10", "203.0.113.0/24"
```

Owner/repo/filename default to this repo's values; override with `-Owner`,
`-Repo`, `-File` if you fork this for a different list.

### gh CLI (simpler, from a local clone)

```bash
# edit ip-list.txt locally, then:
git add ip-list.txt
git commit -m "Update IP list"
git push
```

Either way, PAN-OS picks up the change on its next scheduled EDL refresh — you
can also force an immediate re-check from the EDL object's **Test Source URL**
button or the `commit` + `request system external-list refresh` CLI command.

## Notes / limits

- Max EDL entries depends on PAN-OS version/platform (commonly 50k–300k) —
  check your platform's EDL capacity in the PAN-OS docs if the list grows large.
- Keep the file plain text, UTF-8, LF line endings.
- Since this repo is public, don't put anything sensitive in the list beyond the
  IPs/ranges themselves.
