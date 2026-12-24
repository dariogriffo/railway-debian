<div align="center">

# Railway CLI

**Deploy and manage your Railway projects from the terminal.**

![GitHub Release](https://img.shields.io/github/v/release/railwayapp/cli?display_name=tag&color=%23a6a)
![GitHub License](https://img.shields.io/github/license/railwayapp/cli)

</div>

## About

The Railway CLI (`railway`) talks to your [Railway](https://railway.com)
account: create and link projects, deploy the current directory, run local
commands with a service's environment variables, follow logs, open database
shells, and manage environments, variables, domains and volumes.

Get started:

```sh
railway login
railway init      # or: railway link, for an existing project
railway up        # deploy the current directory
railway run <cmd> # run a local command with the service's variables
```

Shell completions can be generated with `railway completion <bash|zsh|fish>`.

**Updates come through apt.** Installed in `/usr/bin`, the CLI never replaces
itself: `railway upgrade` only prints upgrade instructions and automatic
updates stay off. Use `sudo apt upgrade` instead.

**[Read the documentation](https://docs.railway.com/cli)**
