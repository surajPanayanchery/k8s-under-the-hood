# After running install-script.sh
# to spin up the cluster run this script
# ./start_cluster.sh


# Step 1: Start your standalone etcd database in the background
sudo /usr/local/bin/etcd --listen-client-urls http://127.0.0.1:2379 --advertise-client-urls http://127.0.0.1:2379 > /tmp/etcd.log 2>&1 &

# Step 2: Wait 3 seconds and verify etcd is awake and answering requests
sleep 3
curl http://127.0.0.1:2379/version

# Step 3: Start your containerd container runtime engine
sudo systemctl start containerd

# Step 4: Start the kubelet node agent
sudo systemctl start kubelet

kubectl get nodes
