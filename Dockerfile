FROM openresty/openresty:alpine-fat

RUN opm get SkyLothar/lua-resty-jwt
RUN opm get ledgetech/lua-resty-http

COPY nginx.conf /usr/local/openresty/nginx/conf/nginx.conf
COPY lua /usr/local/openresty/lua