sudo apt-get update
# ca-certificates install a comprehensive library of public Certificate Authority root certificates
# apt-transport-https apt is the package manager in linux, this library allows apt to securely look up and pull code through https
sudo apt-get install apt-transport-https ca-certificates

##### Package Repository Setup
# Download remote cryptography public key from a public server and add it to your system
curl -fsSL https://pkgs.k8s.io/core:/stable:/v1.28/deb/Release.key | sudo gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg
# Scope the key ONLY to the specific Kubernetes repository using [signed-by]
echo 'deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/v1.31/deb/ /' | sudo tee /etc/apt/sources.list.d/kubernetes.list
sudo apt-get update


##### ETCD Installation
# Define the stable production version to fetch
ETCD_VER=v3.5.28

# Download the tarball from GitHub
curl -L https://github.com/etcd-io/etcd/releases/download/${ETCD_VER}/etcd-${ETCD_VER}-linux-amd64.tar.gz -o /tmp/etcd-${ETCD_VER}-linux-amd64.tar.gz
mkdir -p /tmp/etcd-download-test
tar -xvf /tmp/etcd-${ETCD_VER}-linux-amd64.tar.gz -C /tmp/etcd-download-test --strip-components=1
sudo mv /tmp/etcd-download-test/etcd /usr/local/bin/
sudo mv /tmp/etcd-download-test/etcdctl /usr/local/bin/
sudo mv /tmp/etcd-download-test/etcdutl /usr/local/bin/
etcd --version

##### Kubernetes binaries
sudo apt install -y kubelet kubeadm kubectl
sudo apt-mark hold kubelet kubeadm kubectl

##### Containerd Installation

sudo apt update
sudo apt install -y containerd

# 1. Create a service override directory for containerd
sudo mkdir -p /etc/systemd/system/containerd.service.d/

# 2. Write an override configuration that clears out the modprobe prerequisite
cat <<EOF | sudo tee /etc/systemd/system/containerd.service.d/00-wsl-override.conf
[Service]
ExecStartPre=
EOF

# 3. Reload systemd so it reads your new override rule
sudo systemctl daemon-reload

# 4. Restart and check the runtime service status
sudo systemctl restart containerd
sudo systemctl status containerd


# Set parameters required by Kubernetes network plugins
cat <<EOF | sudo tee /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF

# Apply the new sysctl parameters immediately without restarting
sudo sysctl --system

# Update your local package index one more time
sudo apt update


sudo mkdir -p /etc/containerd
containerd config default | sudo tee /etc/containerd/config.toml

# Update the systemdcgroup to true under containerd runtimes
sudo vi /etc/containerd/config.toml
sudo systemctl restart containerd
sudo systemctl enable kubelet


cat <<EOF > kubeadm-config.yaml
apiVersion: kubeadm.k8s.io/v1beta3
kind: ClusterConfiguration
etcd:
  external:
      endpoints:
            - http://127.0.0.1:2379
	    networking:
	      podSubnet: 10.244.0.0/16
	      ---
	      apiVersion: kubelet.config.k8s.io/v1beta1
	      kind: KubeletConfiguration
	      cgroupDriver: systemd
	      failSwapOn: false	
EOF

sudo kubeadm init --config=kubeadm-config.yaml --ignore-preflight-errors=Swap

# Configure local User Access

mkdir -p $HOME/.kube
sudo cp -i /etc/kubernetes/admin.conf $HOME/.kube/config
sudo chown $(id -u):$(id -g) $HOME/.kube/config

kubectl get nodes

kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml

kubectl get nodes


# Step 1: Stop the Kubernetes node agent
sudo systemctl stop kubelet

# Step 2: Stop the container runtime (terminates all running pods)
sudo systemctl stop containerd

# Step 3: Find and terminate your background standalone etcd process
sudo pkill -f /usr/local/bin/etcd
