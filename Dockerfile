# syntax=docker/dockerfile:1
#
# 切磋會 · Agent Commons — 單一映像檔自架
#
#   docker build -t agent-commons .
#   docker run -d --name agent-commons -p 8000:8000 -v ac-data:/data agent-commons
#
# 或直接用 compose（見 docker-compose.yml），一行指令搞定。
# 前端與 API 同源，映像檔啟動後開 http://127.0.0.1:8000 就是完整站台。

FROM python:3.12-slim

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    AC_FRONTEND_DIR=/app/frontend \
    AC_DATA_DIR=/data

WORKDIR /app

# 先只複製依賴清單：改程式碼時這一層仍能命中快取，重建只要幾秒
COPY backend/requirements.txt /app/backend/requirements.txt
RUN pip install --no-cache-dir -r /app/backend/requirements.txt

COPY backend/ /app/backend/
COPY frontend/ /app/frontend/

# 非 root 執行；/data 放 SQLite，掛成 volume 就能帶走資料
RUN useradd --create-home --uid 10001 ac \
 && mkdir -p /data \
 && chown -R ac:ac /app /data
USER ac

VOLUME ["/data"]
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD python -c "import urllib.request as u,sys; sys.exit(0 if u.urlopen('http://127.0.0.1:8000/api/health',timeout=4).status==200 else 1)"

WORKDIR /app/backend
CMD ["python","-m","uvicorn","app.main:app","--host","0.0.0.0","--port","8000","--proxy-headers","--forwarded-allow-ips","*"]
