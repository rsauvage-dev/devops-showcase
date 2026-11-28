FROM debian:trixie
RUN apt-get update
RUN apt-get install -y postgresql postgresql-client netcat-openbsd
RUN mkdir /opt/install
COPY scripts /opt/install/scripts
COPY conf /opt/install/conf
COPY sql /opt/install/sql
RUN mkdir -p /postgres/conf
RUN mkdir -p /postgres/data
RUN chmod -R 0700 /postgres
RUN touch /postgres/pending
RUN chown -R postgres:postgres /postgres
RUN chmod +x /opt/install/scripts/*
USER postgres
CMD ["/opt/install/scripts/start.sh"]
