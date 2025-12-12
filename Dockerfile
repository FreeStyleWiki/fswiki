FROM perl:5.42-slim

# 必要なパッケージのインストール
RUN apt-get update && apt-get install -y \
    apache2 \
    libapache2-mod-perl2 \
    locales \
    make \
    gcc \
    && rm -rf /var/lib/apt/lists/*

# ロケールの設定（EUC-JP対応）
RUN sed -i '/ja_JP.EUC-JP/s/^# //g' /etc/locale.gen && \
    locale-gen ja_JP.EUC-JP && \
    update-locale LANG=ja_JP.EUC-JP

ENV LANG=ja_JP.EUC-JP \
    LC_ALL=ja_JP.EUC-JP

# FreeStyle Wikiで必要なPerlモジュールをインストール
RUN cpan App::cpanminus && \
    cpanm --notest \
    CGI \
    CGI::Session \
    HTML::Template \
    Image::Info \
    Algorithm::Diff \
    Digest::MD5 \
    File::Copy \
    File::Path \
    HTTP::Status

# CGIモジュールを有効化
RUN a2enmod cgi

# 作業ディレクトリを作成
WORKDIR /var/www/fswiki

# FreeStyle Wikiのファイルをコピー
COPY . /var/www/fswiki/

# wiki.cgiのshebangを修正（Perlのパスを正しく設定）
RUN sed -i '1s|^#!/usr/bin/perl|#!/usr/local/bin/perl|' /var/www/fswiki/wiki.cgi

# 必要なディレクトリを作成し、パーミッションを設定
RUN mkdir -p /var/www/fswiki/attach \
    /var/www/fswiki/pdf \
    /var/www/fswiki/backup \
    /var/www/fswiki/log && \
    chown -R www-data:www-data /var/www/fswiki && \
    chmod 755 /var/www/fswiki/attach \
    /var/www/fswiki/pdf \
    /var/www/fswiki/backup \
    /var/www/fswiki/data \
    /var/www/fswiki/log \
    /var/www/fswiki/config && \
    chmod 755 /var/www/fswiki/wiki.cgi && \
    find /var/www/fswiki/data -name "*.wiki" -exec chmod 644 {} \; && \
    find /var/www/fswiki/config -name "*.dat" -exec chmod 644 {} \;

# Apache設定ファイルを作成
RUN echo '<VirtualHost *:80>\n\
    ServerName localhost\n\
    ServerAdmin webmaster@localhost\n\
    DocumentRoot /var/www/fswiki\n\
    \n\
    <Directory /var/www/fswiki>\n\
    Options +ExecCGI -MultiViews +SymLinksIfOwnerMatch\n\
    AddHandler cgi-script .cgi\n\
    DirectoryIndex wiki.cgi\n\
    AllowOverride None\n\
    Require all granted\n\
    Order allow,deny\n\
    Allow from all\n\
    </Directory>\n\
    \n\
    # CGIエラーを詳細に表示\n\
    LogLevel info\n\
    ErrorLog /dev/stderr\n\
    CustomLog /dev/stdout combined\n\
    </VirtualHost>' > /etc/apache2/sites-available/000-default.conf

# Apache環境変数にロケールを設定
RUN echo 'export LANG=ja_JP.EUC-JP' >> /etc/apache2/envvars && \
    echo 'export LC_ALL=ja_JP.EUC-JP' >> /etc/apache2/envvars

# Apacheをフォアグラウンドで実行
CMD ["apache2ctl", "-D", "FOREGROUND"]

EXPOSE 80
