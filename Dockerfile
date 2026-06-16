FROM php:8.4.21-cli

ARG TARGETARCH
ARG TERMINUS_VERSION=4.3.1
ENV DEBIAN_FRONTEND=noninteractive

WORKDIR /app

# Install core tools and build deps used by pecl/xdebug.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      ca-certificates \
      curl \
      gnupg \
      unzip \
      wget \
      xz-utils \
      $PHPIZE_DEPS; \
    rm -rf /var/lib/apt/lists/*

# Install Google Chrome on amd64, and Chromium fallback on arm64.
RUN set -eux; \
    arch="${TARGETARCH:-$(dpkg --print-architecture)}"; \
    apt-get update; \
    if [ "$arch" = "amd64" ]; then \
      mkdir -p /etc/apt/keyrings; \
      curl -fsSL https://dl.google.com/linux/linux_signing_key.pub | gpg --dearmor -o /etc/apt/keyrings/google-chrome.gpg; \
      echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/google-chrome.gpg] http://dl.google.com/linux/chrome/deb/ stable main" > /etc/apt/sources.list.d/google-chrome.list; \
      apt-get update; \
      apt-get install -y --no-install-recommends google-chrome-stable; \
      ln -sf /usr/bin/google-chrome /usr/bin/chrome; \
    else \
      apt-get install -y --no-install-recommends chromium; \
      ln -sf /usr/bin/chromium /usr/bin/google-chrome; \
    fi; \
    rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    pecl install xdebug; \
    docker-php-ext-enable xdebug; \
    { \
      echo "xdebug.mode=develop,debug"; \
      echo "xdebug.start_with_request=trigger"; \
    } > /usr/local/etc/php/conf.d/99-xdebug.ini

RUN set -eux; \
    curl -fsSL -o /usr/local/bin/terminus "https://github.com/pantheon-systems/terminus/releases/download/${TERMINUS_VERSION}/terminus.phar"; \
    chmod +x /usr/local/bin/terminus

COPY --from=composer:2 /usr/bin/composer /usr/local/bin/composer



