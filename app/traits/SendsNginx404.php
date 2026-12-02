<?php

declare(strict_types=1);

/**
 * Renders the stock nginx 404 page. Used for routes that are shut down so
 * they look identical to a request hitting a server where nothing exists.
 */
trait SendsNginx404
{
    protected function nginxNotFound(): \Phalcon\Http\Response
    {
        $this->view->disable();
        $this->response->setStatusCode(404, 'Not Found');
        $this->response->setHeader('Content-Type', 'text/html');
        $this->response->setContent(
            '<html><head><title>404 Not Found</title></head><body>' .
            '<center><h1>404 Not Found</h1></center>' .
            '<hr><center>nginx</center></body></html>'
        );
        return $this->response;
    }
}
