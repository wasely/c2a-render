# c2a-render

Container recipe that runs the crypto2api / memecoinapi gateway on Render's free plan.
Holds no code and no secrets: the gateway is cloned at build time from a private repo with a
read-only deploy key, and every secret is a Render environment variable.

`COMMIT` pins the gateway commit to build (`latest` = tip of main). Changing it busts the build cache.
