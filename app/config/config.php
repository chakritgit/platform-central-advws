<?php

/*
 * Modified: prepend directory path of current file, because of this file own different ENV under between Apache and command line.
 * NOTE: please remove this comment.
 */
defined('BASE_PATH') || define('BASE_PATH', getenv('BASE_PATH') ?: realpath(dirname(__FILE__) . '/../..'));
defined('APP_PATH') || define('APP_PATH', BASE_PATH . '/app');

return new \Phalcon\Config\Config([
    'database' => [
        'adapter'     => 'Mysql',
        'host'        => getenv('DB_HOST') ?: 'localhost',
        'username'    => getenv('DB_USERNAME') ?: 'platform-central',
        'password'    => getenv('DB_PASSWORD') ?: '',
        'dbname'      => getenv('DB_NAME') ?: 'platform-central',
        'charset'     => 'utf8',
    ],
    'application' => [
        'apiControllersDir' => APP_PATH . '/controllers/api',
        'controllersDir'    => APP_PATH . '/controllers/',
        'modelsDir'         => APP_PATH . '/models/',
        'helpersDir'        => APP_PATH . '/helpers/',
        'traitsDir'         => APP_PATH . '/traits/',
        'servicesDir'       => APP_PATH . '/services/',
        'viewsDir'          => APP_PATH . '/views/',
        'cacheDir'          => BASE_PATH . '/cache/',
        'baseUri'           => '/',
    ],
    
    // App Name
    'appName' => 'Platform Central',
    'appPublicName' => 'Platform Central',
    'appDescription' => 'Platform Central',
    
    // Login Path
    'loginPath' => '/login',
    

    // Site Cookie
    'cookie' => [
        'signKey' => getenv('PLATFORM_COOKIE_SIGN_KEY') ?: '',
    ],

    // SMTP2GO Email Service
    'smtp2go' => [
        'api_key' => getenv('SMTP2GO_API_KEY') ?: '',
        'sender' => getenv('SMTP2GO_SENDER') ?: 'HR ADVWS <hr@advws.com>',
    ],

]);
