local redis = require "resty.redis"

local red = redis:new()
red:set_timeout(1000)

local ok, err = red:connect("shared_redis", 6379)
if not ok then
  ngx.log(ngx.ERR, "Redis connect failed (rate limit): ", err)
  -- Redis down ho to rate limiting skip kar do, poora system block mat karo
  return
end

local redis_pass = os.getenv("REDIS_PASSWORD")
if redis_pass then
  red:auth(redis_pass)
end

local client_ip = ngx.var.binary_remote_addr
local key = "rate_limit:" .. ngx.var.remote_addr

local limit = 10        -- max tokens
local window = 60       -- seconds

local count, err = red:incr(key)
if not count then
  ngx.log(ngx.ERR, "Redis INCR failed: ", err)
  return
end

-- Pehli request pe hi expiry set karo
if count == 1 then
  red:expire(key, window)
end

if count > limit then
  local ttl = red:ttl(key)
  ngx.status = 429
  ngx.header["Retry-After"] = ttl
  ngx.header["Content-Type"] = "application/json"
  ngx.say('{"error": "Too many requests. Try again in ' .. ttl .. ' seconds."}')
  return ngx.exit(429)
end

-- Connection ko pool me wapas daal do (reuse ke liye)
local ok, err = red:set_keepalive(10000, 100)