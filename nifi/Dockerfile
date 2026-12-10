FROM apache/nifi:2.4.0

USER root

RUN mkdir -p /opt/nifi/jdbc \
    && curl -fL \
    https://repo.maven.apache.org/maven2/org/postgresql/postgresql/42.7.5/postgresql-42.7.5.jar \
    -o /opt/nifi/jdbc/postgresql-42.7.5.jar \
    && chmod 644 /opt/nifi/jdbc/postgresql-42.7.5.jar

USER nifi