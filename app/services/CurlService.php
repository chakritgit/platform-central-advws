<?php

declare(strict_types=1);

/*
 * CURL Library
 * Created by: Chakrit Pinwanit
 * Purpose: Service Wrapper for easy usage of the PHP Curl
 */

define("CURL_LIB_VERSION", "v1.10.9");
// Time before the request is aborted when attempting to connect.
define("CURL_CONNECT_TIMEOUT", 30);
// Time before the request is aborted.
define("CURL_TIMEOUT", 60);
//Default CONTENT_TYPE_HEADER values
define("CURL_DEFAULT_CONTENT_TYPE_HEADER", "application/json");

global $CURL_CONFIG;

$CURL_CONFIG['CURL_VERBOSE'] = false;                                     //In production this must be FALSE only!!!
$CURL_CONFIG['CURLOPT_SSL_VERIFYHOST_AND_PEER'] = true;                  //In production this must be TRUE only!!!

class CurlService {

    // Request methods
    const REQUEST_GET = 'GET';
    const REQUEST_POST = 'POST';
    const REQUEST_DELETE = 'DELETE';
    const REQUEST_PATCH = 'PATCH';

    /** Function to execute curl request
     *
     * GET/HEAD parameters are encoded into the URL query string — a request
     * body on these methods is invalid HTTP. DELETE never sends a body for
     * empty params (prevents the stray `[]` JSON body); POST/PUT/PATCH always
     * carry the encoded body.
     *
     * @param  string $url
     * @param  string $method
     * @param  array  $headers - Array of key => value header pairs
     * @param  array  $params - Array of key => value parameters
     * @throws Exception
     * @return array{http-status:int,response:string}
     */
    public function execute(string $url, string $method, array $headers = [], array $params = [], bool $paramIsJson = false): array
    {
        global $CURL_CONFIG;

        $method = strtoupper($method);

        if (in_array($method, ['GET', 'HEAD'], true) && $params !== []) {
            $separator = str_contains($url, '?') ? '&' : '?';
            $url .= $separator . http_build_query($params);
            $params = [];
        }

        $ch = curl_init($url);

        $headerLines = [];
        foreach ($headers as $key => $value) {
            $headerLines[] = "{$key}: {$value}";
        }

        curl_setopt_array($ch, $this->genOptions($method, $headerLines));

        if ($paramIsJson){
            $paramsJson = json_encode($params);
        }else{
            $paramsJson = http_build_query($params);
        }
        if (!in_array($method, ['GET', 'HEAD', 'DELETE'], true) || $params !== []) {
            curl_setopt($ch, CURLOPT_POSTFIELDS, $paramsJson);
        }

        $verbose = null;
        //If Verbose mode = ON
        if ($CURL_CONFIG['CURL_VERBOSE']) {
            $verbose = fopen('php://temp', 'w+');
            curl_setopt($ch, CURLOPT_VERBOSE, TRUE);
            curl_setopt($ch, CURLOPT_STDERR, $verbose);
        }
        //Verify host
        if ($CURL_CONFIG['CURLOPT_SSL_VERIFYHOST_AND_PEER'] == FALSE) {
            curl_setopt($ch, CURLOPT_SSL_VERIFYHOST, FALSE);
            curl_setopt($ch, CURLOPT_SSL_VERIFYPEER, FALSE);
        }
        // Make a request or thrown an exception.
        if (($result = curl_exec($ch)) === false) {
            $error = curl_error($ch);
            $error_no = curl_errno($ch);
            curl_close($ch);
            //Show verbose details
            if ($CURL_CONFIG['CURL_VERBOSE']) {
                rewind($verbose);
                $verboseLog = stream_get_contents($verbose);
                var_dump($verboseLog);
            }
            throw new Exception($error, $error_no);
        }
        //Show verbose details
        if ($CURL_CONFIG['CURL_VERBOSE']) {
            $headerSent = curl_getinfo($ch, CURLINFO_HEADER_OUT);
            var_dump("Header Sent:" . $headerSent);
            var_dump("Params:" . $paramsJson);
            rewind($verbose);
            $verboseLog = stream_get_contents($verbose);
            var_dump("Verbose Log:" . $verboseLog);
        }
        $CURL_STATUS = curl_getinfo($ch, CURLINFO_HTTP_CODE);
        unset($ch);
        $RETURN_DATA = array("http-status" => $CURL_STATUS, "response" => $result);
        return $RETURN_DATA;
    }

    /**
     * Creates an option for php-curl from the given request method and headers.
     * TLS version is intentionally NOT pinned: modern cURL negotiates TLS 1.2+
     * correctly on its own, and the former TLS 1.0 pin was both insecure and
     * incompatible with endpoints that have dropped TLS 1.0.
     */
    private function genOptions(string $method, array $headerLines): array
    {
        $userAgent = "CURL-LIB/" . CURL_LIB_VERSION . " PHP/" . phpversion();

        $options = array(
            // Set the HTTP version to 1.1.
            CURLOPT_HTTP_VERSION => CURL_HTTP_VERSION_1_1,
            // Set the request method.
            CURLOPT_CUSTOMREQUEST => $method,
            // Make php-curl returns the data as string.
            CURLOPT_RETURNTRANSFER => true,
            CURLOPT_HTTPAUTH => CURLAUTH_ANY,
            // Set the HTTP Header
            CURLOPT_HTTPHEADER => $headerLines,
            // Include the header in the output. (True/False)
            CURLOPT_HEADER => true,
            // Track the header request string and set the referer on redirect.
            CURLINFO_HEADER_OUT => true,
            CURLOPT_AUTOREFERER => true,
            // Time before the request is aborted.
            CURLOPT_TIMEOUT => CURL_TIMEOUT,
            // Time before the request is aborted when attempting to connect.
            CURLOPT_CONNECTTIMEOUT => CURL_CONNECT_TIMEOUT,
        );

        // Config UserAgent
        $options += array(CURLOPT_USERAGENT => $userAgent);
        return $options;
    }

}
