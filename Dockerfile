ARG RUBY_VERSION=3.1
ARG DISTRO_NAME=bullseye

FROM ruby:$RUBY_VERSION-$DISTRO_NAME

# Bullseye's Java 11 security packages are served by the signed Debian archive.
RUN sed -i 's|http://deb.debian.org/debian-security|https://archive.debian.org/debian-security|g' /etc/apt/sources.list && \
  apt-get -o Acquire::Retries=3 update && apt-get -o Acquire::Retries=3 install -y --no-install-recommends \
  git \
  build-essential \
  openjdk-11-jre-headless \
  raptor2-utils \
  && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /srv/ontoportal/ontologies_api
RUN mkdir -p /srv/ontoportal/bundle
RUN mkdir -p /srv/ontoportal/ontologies_api/.bundle
COPY Gemfile* /srv/ontoportal/ontologies_api/
WORKDIR /srv/ontoportal/ontologies_api

ENV BUNDLE_PATH=/srv/ontoportal/bundle
ENV BUNDLE_APP_CONFIG=/srv/ontoportal/ontologies_api/.bundle
ENV BUNDLE_WITHOUT="development test"
ENV BUNDLE_DEPLOYMENT=true

# In production (no ONTLD_PATH), install dependencies at build time
# In development, dependencies are installed at runtime when volume is mounted
ARG INSTALL_DEPS=true
RUN if [ "$INSTALL_DEPS" = "true" ]; then \
      bundle install --jobs 4 --retry 3; \
    fi

COPY . /srv/ontoportal/ontologies_api

RUN cp /srv/ontoportal/ontologies_api/config/environments/config.rb.sample /srv/ontoportal/ontologies_api/config/environments/development.rb

EXPOSE 9393
CMD ["bundle", "exec", "rackup", "-p", "9393", "--host", "0.0.0.0"]
