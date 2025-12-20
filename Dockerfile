# Start from Debian 7 (Wheezy) which natively supported Apache 2.2
FROM debian:wheezy

#  Update Repository Sources to 'archive.debian.org' (Wheezy is EOL)
RUN echo "deb http://archive.debian.org/debian wheezy main" > /etc/apt/sources.list && \
    echo "deb http://archive.debian.org/debian-security wheezy/updates main" >> /etc/apt/sources.list && \
    # Ignore the validity check for old release files
    echo "Acquire::Check-Valid-Until false;" > /etc/apt/apt.conf.d/99ignore-valid-until

# Install Apache 2.2 and Build Dependencies for PHP
# We use --force-yes because archive keys might be expired
RUN apt-get update && apt-get install -y --force-yes \
    apache2-mpm-prefork \
    apache2-prefork-dev \
    build-essential \
    curl \
    vim \
    libxml2-dev \
    libcurl4-openssl-dev \
    libssl-dev \
    libsqlite3-dev \
    libpng-dev \
    libjpeg-dev \
    libfreetype6-dev \
    libmcrypt-dev \
    && rm -rf /var/lib/apt/lists/*

# Download and Compile PHP 5.6.34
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

# Create custom php.ini with disabled functions
RUN mkdir -p /etc/php5/apache2 && \
    cp php-5.6.34/php.ini-production /etc/php5/apache2/php.ini && \
    echo "disable_functions = chown,chmod,curl_init,curl_exec,get_current_user,php_uname,putenv,set_time_limit,getmyuid,getmypid,dl,ini_alter,ini_restore,ini_set,exec,passthru,system,popen,pclose,leak,mysql_list_dbs,listen,chgrp,disk_total_space,disk_free_space,rmdir,realpath,tmpfile,link,shell_exec,proc_open,chroot,openlog,closelog,syslog,flock,socket_create_listen,socket_accept,socket_listen,sleep,usleep,umask,set_include_path,restore_include_path,symlink,setlocale,imagerotate" >> /etc/php5/apache2/php.ini

# Clean up source files to reduce image size
RUN rm -rf /usr/src/php-5.6.34*

# Configure Apache to handle PHP files
RUN echo "LoadModule php5_module /usr/lib/apache2/modules/libphp5.so" > /etc/apache2/mods-available/php5.load && \
    echo "<FilesMatch \.php$>" > /etc/apache2/mods-available/php5.conf && \
    echo "    SetHandler application/x-httpd-php" >> /etc/apache2/mods-available/php5.conf && \
    echo "</FilesMatch>" >> /etc/apache2/mods-available/php5.conf && \
    a2enmod php5

# Enable mod_rewrite
RUN a2enmod rewrite

# Change AllowOverrid None to AllowOverride All
RUN sed -i \
    '/<Directory \/var\/www\/>/,/<\/Directory>/ s/AllowOverride None/AllowOverride All/' \
    /etc/apache2/sites-available/default

# Expose Port and Start Apache in Foreground
EXPOSE 80

# redirect logs to stdout/stderr
RUN ln -sf /dev/stdout /var/log/apache2/access.log && \
    ln -sf /dev/stderr /var/log/apache2/error.log
    

# Run Apache in the foreground
CMD ["/usr/sbin/apache2ctl", "-D", "FOREGROUND"]
