FROM debian:trixie
RUN apt-get update
RUN apt-get install -y postgresql-19 postgresql-19-client
RUN mkdir /opt/install
COPY start.sh /opt/install/start.sh
COPY conf /opt/install/conf
COPY sql /opt/install/sql
RUN mkdir -p /postgres/conf
RUN mkdir -p /postgres/data
RUN chown -R postgres:postgres /postgres
USER postgres
CMD ["/opt/install/start.sh"]
