FROM debian:trixie
RUN apt-get update
RUN apt-get install -y postgresql postgresql-client
RUN mkdir /opt/install
COPY start.sh /opt/install/start.sh
COPY conf /opt/install/conf
COPY sql /opt/install/sql
COPY scripts /opt/install/scripts
RUN mkdir -p /postgres/conf
RUN mkdir -p /postgres/data
RUN chmod 0700 /postgres/data
RUN chown -R postgres:postgres /postgres
RUN chmod +x /opt/install/start.sh
USER postgres
CMD ["/opt/install/start.sh"]
