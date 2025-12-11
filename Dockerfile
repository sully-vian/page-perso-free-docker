# Start from Debian 7 (Wheezy) which natively supported Apache 2.2
FROM debian:wheezy

# 1. Update Repository Sources to 'archive.debian.org' (Wheezy is EOL)
RUN echo "deb http://archive.debian.org/debian wheezy main" > /etc/apt/sources.list && \
    echo "deb http://archive.debian.org/debian-security wheezy/updates main" >> /etc/apt/sources.list && \
    # Ignore the validity check for old release files
    echo "Acquire::Check-Valid-Until false;" > /etc/apt/apt.conf.d/99ignore-valid-until

# 2. Install Apache 2.2 and Build Dependencies for PHP
# We use --force-yes because archive keys might be expired
RUN apt-get update && apt-get install -y --force-yes \
    apache2-mpm-prefork \
    apache2-prefork-dev \
    build-essential \
    curl \
    libxml2-dev \
    libcurl4-openssl-dev \
    libssl-dev \
    libsqlite3-dev \
    libpng-dev \
    libjpeg-dev \
    libfreetype6-dev \
    libmcrypt-dev \
    && rm -rf /var/lib/apt/lists/*

# 3. Download and Compile PHP 5.6.34
WORKDIR /usr/src
RUN curl -O https://www.php.net/distributions/php-5.6.34.tar.gz && \
    tar -xvf php-5.6.34.tar.gz && \
    cd php-5.6.34 && \
    ./configure \
    --with-apxs2=/usr/bin/apxs2 \
    --with-config-file-path=/etc/php5/apache2 \
    --with-mysql \
    --with-mysqli \
    --with-pdo-mysql \
    --with-openssl \
    --with-curl \
    --with-zlib \
    --with-gd \
    --with-jpeg-dir \
    --with-png-dir \
    --with-freetype-dir \
    --with-mcrypt \
    --enable-mbstring \
    --enable-zip \
    --enable-soap && \
    make && \
    make install

# 4. Configure Apache to handle PHP files
RUN echo "LoadModule php5_module /usr/lib/apache2/modules/libphp5.so" > /etc/apache2/mods-available/php5.load && \
    echo "<FilesMatch \.php$>" > /etc/apache2/mods-available/php5.conf && \
    echo "    SetHandler application/x-httpd-php" >> /etc/apache2/mods-available/php5.conf && \
    echo "</FilesMatch>" >> /etc/apache2/mods-available/php5.conf && \
    a2enmod php5

# 5. Expose Port and Start Apache in Foreground
EXPOSE 80

# Clean up source files to reduce image size
RUN rm -rf /usr/src/php-5.6.34*

# Run Apache in the foreground
CMD ["/usr/sbin/apache2ctl", "-D", "FOREGROUND"]
