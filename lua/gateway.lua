local rate_limit = require "rate_limit"
local auth_check = require "auth_check"

rate_limit.check()
auth_check.check()