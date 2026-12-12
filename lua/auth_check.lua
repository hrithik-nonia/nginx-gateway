local _M = {}

function _M.check()
    local redis = require "resty.redis"
    local jwt = require "resty.jwt"

    local auth_header = ngx.var.http_authorization
    if not auth_header then
        ngx.status = 401
        ngx.header["Content-Type"] = "application/json"
        ngx.say('{"error": "Missing Authorization header"}')
        return ngx.exit(401)
    end

    local token = string.match(auth_header, "Bearer%s+(.+)")
    if not token then
        ngx.status = 401
        ngx.header["Content-Type"] = "application/json"
        ngx.say('{"error": "Invalid Authorization format"}')
        return ngx.exit(401)
    end

    local jwt_secret = os.getenv("JWT_ACCESS_SECRET")
    local verified = jwt:verify(jwt_secret, token)

    if not verified.verified then
        ngx.status = 401
        ngx.header["Content-Type"] = "application/json"
        ngx.say('{"error": "Invalid or expired token"}')
        return ngx.exit(401)
    end

    local user_id = verified.payload.userId

    local red = redis:new()
    red:set_timeout(1000)

    local ok, err = red:connect("shared_redis", 6379)
    if not ok then
        ngx.log(ngx.ERR, "Redis connect failed (auth check): ", err)
        return
    end

    local redis_pass = os.getenv("REDIS_PASSWORD")
    if redis_pass then
        red:auth(redis_pass)
    end

    local cache_key = "user_cache:" .. user_id
    local cached_data = red:get(cache_key)

    if cached_data and cached_data ~= ngx.null then
        ngx.header["Content-Type"] = "application/json"
        ngx.header["X-Cache"] = "HIT"
        ngx.say(cached_data)
        return ngx.exit(200)
    end

    ngx.header["X-Cache"] = "MISS"
    ngx.req.set_header("X-User-Id", user_id)

    red:set_keepalive(10000, 100)
end

return _M