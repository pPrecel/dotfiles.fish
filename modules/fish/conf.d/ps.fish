# This file contains helpful functions for testing and debugging purposes

set __FISH_CONFIG "$HOME/.config/fish"

function ps_config --description "Source all configuration fish files"
    code "$__FISH_CONFIG"
end

function ps_echo_server --description "Echo server that prints the received data to stdout"
    set PORT "$(__arg_opt_value $argv[1] 8181)"

    __ps_debug_print "Starting echo server on port $PORT..."
    python3 -c "import http.server

class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        print(f'Path: {self.path}\nHeaders: {self.headers}')
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b'OK')

    def do_POST(self):
        length = int(self.headers.get('Content-Length', 0))
        body = self.rfile.read(length)
        print(f'Path: {self.path}\nHeaders: {self.headers}\nBody: {body}')
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b'OK')

http.server.HTTPServer(('0.0.0.0', $PORT), Handler).serve_forever()"
end

function ps_kcp_switch --description "Switch to a KCP shoot cluster by setting the appropriate environment variables and kubeconfig"
    set -lx LANDSCAPE prod
    set -lx SHOOT "$(__arg_req_value "$argv[1]" "Shoot is required. Usage: ps_kcp_switch [landscape/]shoot")"
        or return 1

    if string match -q '*/*' -- "$SHOOT"
        set -l PARTS (string split -m 1 '/' -- "$SHOOT")
        set LANDSCAPE "$PARTS[1]"
        set SHOOT "$PARTS[2]"
    end

    __ps_debug_print "Switching context to: $LANDSCAPE/$SHOOT"
 
    set -lx KCPCONFIG "$HOME/.kcp/config-$LANDSCAPE.yaml"
    kcp kubeconfig -c $SHOOT -o /tmp/$SHOOT.yaml
        or return 1

    # exports for the current shell session
    set -gx KCPCONFIG $KCPCONFIG
    set -gx KUBECONFIG /tmp/$SHOOT.yaml
end

function ps_k3d --description "Create k3d cluster with calico CNI plugin"
    set -l CUSTOM_FLAGS ()
    test -f "$__FISH_CONFIG/secrets/k3d_registries.yml"
        and set -a CUSTOM_FLAGS --registry-config $__FISH_CONFIG/secrets/k3d_registries.yml
        and __ps_debug_print "Using custom registry config"
        or __ps_debug_print "No custom registry config found, using default"

    k3d cluster create \
        --agents 1 \
        --image rancher/k3s:v1.34.3-k3s1 \
        --port 80:80@loadbalancer \
        --port 443:443@loadbalancer \
        --k3s-arg "--flannel-backend=none@server:*" \
        --k3s-arg "--disable=traefik@server:0" $CUSTOM_FLAGS
        or return 1
    
    kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.31.3/manifests/operator-crds.yaml
    kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.31.3/manifests/tigera-operator.yaml
    kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.31.3/manifests/custom-resources.yaml
    # Wait until CoreDNS is ready
    kubectl rollout status -n kube-system deployment coredns
    # Patch the CNI config to make sure it is set up same as with the default Flannel backend
    kubectl patch installation default \
        --type=merge -p '{"spec":{"cni":{"binDir":"/var/lib/rancher/k3s/data/cni", "confDir":"/var/lib/rancher/k3s/agent/etc/cni/net.d"}}}'
end

function __arg_opt_value --description "Returns the first argument if it is not empty, otherwise returns the second argument"
    if test ! -z "$argv[1]"
        echo -n $argv[1]
    else
        echo -n $argv[2]
    end
end

function __arg_req_value --description "Checks if the first argument is not empty, otherwise prints an error message and exits with status 1"
    if test -z "$argv[1]"
        echo "Error: $argv[2]" >&2
        return 1
    end

    echo $argv[1]
end

function __ps_debug_print --description "Prints the provided arguments with a debug prefix"
    echo (set_color yellow)"[PS]"(set_color normal) $argv
end
