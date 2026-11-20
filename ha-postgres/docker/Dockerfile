FROM postgres:18.7-trixie
COPY init.sh /docker-entrypoint-initdb.d/01.init.sh
COPY sql/ /docker-entrypoint-initdb.d/sql/
RUN chmod +x /docker-entrypoint-initdb.d/01.init.sh
