# To stop the running cluster run this script
# ./stop_cluster.sh


# Step 1: Stop the Kubernetes node agent
sudo systemctl stop kubelet
# Step 2: Stop the container runtime (terminates all running pods)
sudo systemctl stop containerd
# Step 3: Find and terminate your background standalone etcd process
sudo pkill -f /usr/local/bin/etcd
