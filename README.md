# 42adv-Inception-of-Things

Kubernetes from a developer's perspective

## Vocabulary

- `Kubernetes (K8s)`: an orchestrator. You describe what you want in YAML ("3 copies of this container, reachable on port 80"), and it keeps reality matching that description: it restarts crashed containers, reschedules them, and so on.
- `K3s`: a lightweight Kubernetes distribution from Rancher. It is a single binary that bundles Traefik (an ingress controller), CoreDNS, a local storage provisioner, and kubectl. It is ideal for small VMs.
- `K3d`: K3s running inside Docker containers. Each "node" is a container, not a VM. A cluster takes seconds to create and destroy.
- `Vagrant`: "infrastructure as code" for VMs. A Vagrantfile describes machines (box, CPU, RAM, network, provisioning scripts), and vagrant up builds them reproducibly.


## Vagrant

Vagrant is an open-source command-line tool created by HashiCorp for building, configuring, and managing portable virtual machine (VM) development environments.

Run Vagrant directly on Windows is more recommended that run it inside WSL, because virtualization providers (like VirtualBox or Hyper-V) run on the Windows host, Vagrant inside WSL still has to bridge back to Windows.

### Vagrantfile

```
Vagrant.configure("2") do |config|
  config.vm.box = "bento/debian-12"
  config.vm.hostname = "vm1"
  config.vm.network "private_network", ip: "192.168.56.110"
end

```

### Vagrant commands

- `vagrant init bento/debian-13` : initializes a new Vagrant environment by creating a Vagrantfile

- `vagrant up`

- `vagrant status`

- `vagrant ssh` + name of machine : connect to machine by SSH

- `vagrant halt`: stops the vagrant machine

- `vagrant suspend`: hibernate the vagrant machine

- `vagrant destroy`: stops and deletes all traces of the vagrant machine

- `vagrant validate`: validate Vagrantfile

- `vagrant global-status`

- `vagrant rsync <vm-name>`        # copy the fixed file into /vagrant
- `vagrant provision <vm-name>`    # re-runs install.sh; the cluster/Argo CD steps are skipped or re-applied safely

## Kubernetes (K8s)

Kubernetes (K8s) is an open-source container orchestration system that automates the deployment, scaling, and management of containerized applications.

### Kubernetes Architecture

#### Kubernetes cluster architecture:

- Master Server (Master node): Control Plane, Responsible for Kubernetes 'State' environment, it's made up of 4 key components:
  - Kube-API Server: Frontend for Kubernetes control plane, All changes go through the API
  - Kube-Scheduler: Watched for newly created pods with no assigned nodes, Assigns Pods to Worker Servers, Accounts for factors like CPU, System Architecture and Policies.
  - Kube-Controllers: Kubernetes have many control managers which are responsible for the state of cluster. It's the controller's job to move Kubernetes state towards what's known as the desired state.
  - EtcD: Cluster Config Data saved to EtcD, which used as shared storage between nodes, Distributed key-value storage that all control nodes can access

- Worker Nodes: Responsible for 'Workload' of running containers, it's made up of following components:
  - Runtimes: software responsible for running containers
  - Kubelet: an agent that runs on each node in cluster responsible for making sure that containers are running in a pod
  - Kube-Proxy: network agent responsible for maintaining network rules for communication between container pods

#### Logical components

- Pods & Manifests:
  - Pods are the smallest deployable unit that we can create and manage in Kubernetes. A pod is a group of one or more containers with shared storage and network resources and specification for how to run containers.

  - manifest files: `yml` files to create pod (similar with Docker-compose)

- Deployments & ReplicaSets:
  - Deployments allow easy management of pods
  - Enable scaling through ReplicaSets as well as Rollouts/Rollbacks

- Services (svc)
  - Services allow communication to your pods by exposing them as a network service, load balancing incomming connections to pods that can dynamically shift throughout a kubernetes cluster.
  - Services selects pods based on the criteria specified by its selector (Labels: Tier=Fronend/Backend/etc)

- Volumes, ConfigMaps, Secrets
  - Volume is a directory (`/var/data/myapp`) which is accessible to the containers in a pod. Data in volume will persist no matter what happens to the containers whether they crash / get restarted or removed, the data will remain. The medium that backs the volume depends on the particular volume type used.
  - ConfigMaps (cm) and Secrets (secret) are other ways to expose data to containers in a pod.
    - Both ConfigMaps and Secrets store data in the same way: using Key-Value pairs.
    - Difference: ConfigMaps are meant for plain text data, used to inject configuration data into pod containers while Secrets use encryped data and used for passwords, API Keys, etc...

### minikube

- Commands:
  - minikube start --container-runtime=docker
  - minikube status
  - minikube dashboard
  - minikube stop
  - minikube delete

### kubectl - `k`

`kubectl` is the Kubernetes command-line client.

- set alias: `echo 'alias k=kubectl' >>~/.bashrc`
- config file: `cat ~/.kube/config`
- Commands:
  - k config view
  - k cluster-info
  - k get nodes : to have nodes running in cluster
  - k describe node <node-name> : to have details about a node
  - k cordon <node-name> : to stop a node (Status: Ready,SchedulingDisabled)
  - k uncordon <node-name> : to bring node back online (Status: Ready)

- To get more info
  - k api-resouces
  - k explain service
  - k explain deployment

- Namespace & Creating / Handeling resources:
  - k get namespace
  - k create namespace <new-namespace>
  - k describe namespace prod
  - k delete namespace <namespace>
  - k create -f <manifest-file.yml>

- CoreDNS is a DNS server that serves as the Kubernetes cluster DNS

- Deploy simple app
  - k get pods
  - k get pods -n <namespace> (specific pods running in that namespace)
  - k get pods -A (all namespaces)
  - kubectl create deployment hello-node (-n <namespace>) --image=registry.k8s.io/e2e-test-images/agnhost:2.53 -- /agnhost netexec --http-port=8080 
  - k get events : to get everything happenning in kube
  - k describe deploy hello-node -n dev
  - kubectl get endpoints hello-node -n dev

  - k get deployments.apps
  - k get replicasets.apps
  - k describe pod <pod-name>
  - kubectl delete deployment hello-node -n dev

  - kubectl port-forward svc/app-two 8080:80 : to view app from browser

- How to access to this app on this pod from outside? => We need Create Service in front of this pod, to access service and service can load balance connections to the containers in this pod:
  - k expose deployment hello-node --type=LoadBalancer --port=8080 (-n dev)
  - k get services (-n dev)
  
  - minikube service hello-node (-n dev) : Run service

- Apply manifest-file to deployment
  - k apply -f v1.yml

- When change ConfigMap, should change also its name: `name: myconfigmap.v1.1`, to help deployment configures new change

- Set amount of resource that pods can consume with request / limit

- Troubleshoots :
  - k logs -f -l app=<name in selector/matchLabels/app>

- Rollout
  - k rollout restart deployment mydeployment

- Drain all pods of a node
  - k cordon minikube
  - k drain minikube --ignore-daemonsets=true --force --delete-emptydir-data
- To bring that node back:
  - k uncordon minikube

- Build docker image inside a node
  - minikube image build -t name:1.0 . (in same folder with Dockerfile)
  - minikube image ls
  - minikube image rm <image-name>

- Ingress:
Make your HTTP (or HTTPS) network service available using a protocol-aware configuration mechanism, that understands web concepts like URIs, hostnames, paths, and more. The Ingress concept lets you map traffic to different backends based on rules you define via the Kubernetes API.


### k3s

- Install: `curl -sfL https://get.k3s.io | sh -`
- Using: `sudo systemctl status k3s`
- Stop: `sudo systemctl stop k3s`

Installing K3s: your first practical experience
Let's start with a single Debian 13 machine.

K3s officially supports modern Linux distributions, including Debian-based systems.

Step 1 — Install K3s
curl -sfL https://get.k3s.io | sh -


This installs K3s as a system service.

Step 2 — Check the service
sudo systemctl status k3s


Step 3 — Check your nodes
sudo k3s kubectl get nodes


Expected output:
NAME       STATUS   ROLES                  AGE   VERSION
debian     Ready    control-plane,master   1m    v1.xx.x+k3s


Step 4 — Check your Pods
sudo k3s kubectl get pods -A


You should see system components such as:
- CoreDNS
- Traefik
- Local-path-provisioner
- Metrics-server
Step 5 — Deploy an application
sudo k3s kubectl create deployment nginx \
  --image=nginx:latest


Then:
sudo k3s kubectl get deployments
sudo k3s kubectl get pods


Congratulations: you now have a functional Kubernetes cluster running Nginx.

```bash
curl -sfL https://get.k3s.io | K3S_URL=https://myserver:6443 K3S_TOKEN=mynodetoken sh -
```

The official installation guide also explains how to add worker nodes using K3S_URL and K3S_TOKEN.
- `K3S_TOKEN` : Le K3S_TOKEN est le mot de passe qui permet aux workers de se connecter au serveur.
- `K3S_URL` : C'est simplement l'adresse à laquelle l'agent va contacter le server pour rejoindre le cluster.
- `INSTALL_K3S_EXEC` : explicitement à K3s d'écouter sur la bonne IP


> `K3S_URL=https://192.168.56.110:6443`
> - https:// : la connexion est chiffree
> address : IP de la VM server (VM1)
> :6443 : port sur lequel l'API Server de K3s ecoute (toujour 6643 par default)



```bash
#coté Serveur : 
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="server --node-ip=192.168.56.110 --bind-address=192.168.56.110” K3S_TOKEN="TestToken42" sh - 

#coté agent/worker : 
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="agent --node-ip=192.168.56.111" K3S_URL=https://192.168.56.110:6443 K3S_TOKEN="TestToken42" sh - 

--bind-address : IP sur laquelle K3s écoute les connexions
--node-ip : IP que ce nœud utilise pour communiquer dans le cluster
```

### k3d

k3d runs lightweight k3s clusters inside Docker containers for fast spin-up and low memory use, while minikube runs full upstream Kubernetes inside a VM or container with rich built-in add-ons. 

- Install:
  - Install `kubectl` first:

  ```bash
    VER=$(curl -Ls https://dl.k8s.io/release/stable.txt)
    curl -LO "https://dl.k8s.io/release/${VER}/bin/linux/amd64/kubectl"
    sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    rm kubectl
    kubectl version --client
  ```

  - Download k3d:
  
  ```bash
    curl -Lo k3d https://github.com/k3d-io/k3d/releases/latest/download/k3d-linux-amd64
    sudo install -m 0755 k3d /usr/local/bin/k3d
    rm k3d
    k3d version
  ```

- Commands:
  - k3d cluster create p2 -p "8888:8888@loadbalancer"
  - k3d cluster list
  - k3d cluster stop p2    # free resources without deleting
  - k3d cluster start p2
  - k3d cluster delete p2  # remove it completely

  - k config current-context : to check we are in which cluster to run manifest files...
  - kubectl config get-contexts              # list every cluster; the * marks the active one
  - kubectl config use-context <cluster-name>       # switch to another one (use a name from the list)

  - k get pods -A --context k3d-p2 : get pods of a cluster without changing current cluster

- Map host port 80 straight to Traefik's port 80
  - k3d cluster edit p2 --port-add "80:80@loadbalancer"
  - k3d cluster edit p2 --port-delete "8888:8888@loadbalancer"
Or create directly when creating cluster
  - k3d cluster create p2 -p "80:80@loadbalancer"
Check:
  - docker ps --filter name=serverlb --format "{{.Names}}  {{.Ports}}"   # should now show 80->80

### Part 3:

- Create cluster
  `k3d cluster create p3 -p "8888:8888@loadbalancer"`
- Make sure that we are in this cluster
  `k config get-contexts`
- Create namespaces
  `kubectl create namespace argocd 2>/dev/null || true`   # ignore the error
  `kubectl create namespace dev 2>/dev/null || true`
- Check if we have 2 namespaces
  `k get ns`
- Then continue create ArgoCD (in ArgoCD part)

## GitOps

 GitOps is an operational framework that uses Git repositories as the single source of truth to declaratively manage and automate infrastructure and application deployments. Changes happen through Git pull requests, and automated agents reconcile live environments to match the declared state in Git.

Push vs Pull deployment
- Push:
`[Developer] --push--> [Git repo] --trigger--> [CI/CD pipeline (Jenskins, Github Actions)] --PUSH--> [Cluster (Kubernetes/VM...)]`

- Pull:
`[Developer] --push--> [Git repo] <--PULL-- [CLUSTER: [GitOps agent (ArgoCD/Flux)] --apply--> [Workload (pods/services,...)]]`

=> Sécurité : avec le push, vos credentials Kubernetes doivent vivre quelque part dans votre CI/CD (secrets GitHub Actions, variables Jenkins…). Avec le pull, l'agent tourne dans le cluster et s'authentifie localement — aucune credential n'est exposée à l'extérieur.

=> Détection de drift : si quelqu'un modifie manuellement une ressource dans le cluster (un kubectl edit direct), le pull model s'en aperçoit immédiatement et remet l'état souhaité. Le push model ne s'en rend compte que lors du prochain déploiement.

=> Résilience réseau : l'agent pull depuis Git, donc c'est le cluster qui initie la connexion sortante vers GitHub/GitLab. Aucun accès entrant vers le cluster n'est nécessaire — pratique derrière un firewall strict.



## Argo CD

Argo CD is a declarative, GitOps continuous delivery tool for Kubernetes that keeps cluster states aligned with configurations stored in Git repositories.

`Git as source of truth`

### Install & Config

This will create a new `argocd` namespace for ArgoCD service and app resource

```
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
```

- Le service “argocd-server” est le service qui nous permet de voir et manipuler ArgoCD via son interface web. Ce service est accessible via le port 80 ou 443 du cluster. Il faut donc faire un forward_port pour y accéder depuis ma machine hôte.

```
<!-- kubectl patch svc argocd-server -n argocd -p '{"spec": {"type": "LoadBalancer"}}' -->
<!-- just do port-forward directly, don't need change port type -->
kubectl port-forward svc/argocd-server -n argocd 8080:443 --address 0.0.0.0
```

- Se connecter:
  username: `admin`
  pass: 
  
    ```bash
    kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo
    ```

- Config in file (`application.yml`)
  - path (of survey): Point it at a folder that contains only the app manifests (`deployment.yml`), not ArgoCD config file `application.yml` itself

  apply: `k apply -f /path/to/argocd/application.yml`

### Traefik

Traefik (pronounced "traffic") is an open-source reverse proxy, load balancer, and Kubernetes ingress controller built in Go.

Traefik breaks traffic handling down into five core pieces:
• Entrypoints: The network ports Traefik listens on (such as 80 for HTTP or 443 for HTTPS).
• Providers: Integrations (Docker, Kubernetes, Consul, Nomad, file configs) that watch your environment and supply dynamic configuration.
• Routers: Rules that match incoming requests—by domain, path prefix, headers, or TLS—and send them where they belong.
• Middlewares: Request/response transformers or guards, such as rate limiting, path stripping, authentication, headers, or circuit breakers.
• Services: The backend targets that receive the traffic, complete with load balancing and health checks.


## GitLab

- Based on part 3
- Create namespace `gitlab`

### GitLab - A complete HomeLab deployment

#### GitLab Architecture

- 1 GitLab Instance (or GitLab Server):
  - Hosts application code and pipeline configuration
  - GitLab configurations
  - Manages pipeline executions
  => GitLab is the platform where you store your repositories and manage pipelines.

- Multiple GitLab Runners: separated machines connected to GitLab server machine
  - Agents that run the CI/CD jobs
  - GitLab Server assigns pipeline jobs to available Runners
  => GitLab Runner executes the jobs defined in `.gitlab-ci.yml`.

GitLab needs about 4 GB of RAM just for itself. If Part 3 runs inside your Vagrant VM, give the VM at least 8 GB and 4 CPUs.

Port  | Path
|---|---
8888	| Browser → Vagrant → k3d load balancer → app Service (LoadBalancer)
8181	| Browser → Vagrant → k3d load balancer → GitLab Service (LoadBalancer)
8080	| Browser → Vagrant → kubectl port-forward → Argo CD pod
```

## Part 1: A real two-node cluster with Vagrant + K3s

Goal: understand the control plane / worker split by building it by hand.

Machine	Hostname	IP	K3s role
Server	tat-nguyS	192.168.56.110	server (control plane: API server, scheduler, etcd/sqlite)
ServerWorker	tat-nguySW	192.168.56.111	agent (runs workloads, joins the server)

How the join works. The server generates a token at /var/lib/rancher/k3s/server/node-token. The agent needs that token plus K3S_URL=https://192.168.56.110:6443. There are two common ways to pass the token:

Write it into the shared /vagrant folder from the server's provisioning script, then read it from the agent's script.
Set a fixed K3S_TOKEN yourself in both scripts.

The classic trap. Each VM gets two interfaces:

A NAT interface (10.0.2.15), the same on every VM.
The private-network interface (192.168.56.x).

K3s will often pick the NAT one. The node then shows the wrong INTERNAL-IP, and pod networking between nodes breaks. Fix it explicitly with --node-ip=192.168.56.110 and --flannel-iface=<your 192.168.56 interface>. The interface is something like enp0s8 or eth1; check it with ip a.

Other requirements decoded:

"Modern practices" + box_url. The HashiCorp box registry isn't guaranteed after 2026. You must either point config.vm.box_url at a .box file the distribution publishes itself, or build your own box with Packer. Check your chosen distro's official download mirrors for Vagrant boxes, and confirm it's the latest stable release.
Passwordless SSH. vagrant ssh already does this through key-based auth. Make sure you understand which key is used and where it lives.
kubectl. K3s ships it (k3s kubectl, usually symlinked as kubectl). The kubeconfig lives at /etc/rancher/k3s/k3s.yaml. Use --write-kubeconfig-mode 644 so the vagrant user can read it.
Resources. 1 CPU and 512 MB–1 GB per VM. In practice 1024 MB is much more comfortable for the server.

Success check: kubectl get nodes -o wide shows both nodes Ready with the 192.168.56.x IPs.

Part 2: Three apps behind one IP (Ingress)

Goal: learn how Kubernetes exposes apps to the outside world. This uses one VM, tat-nguyS, with K3s in server mode.

There are three layers to understand:

Deployment: "run N replicas of this container." app1 and app3 get 1 replica each, and app2 gets 3 (replicas: 3).
Service (ClusterIP): a stable internal IP and DNS name that load-balances across a Deployment's pods. Pods die and change IPs, but Services don't.
Ingress: an HTTP router at the cluster edge. K3s's built-in Traefik listens on port 80 of the node and routes by the Host header:
Host: app1.com → app1 service
Host: app2.com → app2 service (which spreads requests across the 3 pods)
anything else → app3, via a rule with no host, or defaultBackend

This is called name-based virtual hosting. One IP serves many sites, and it is exactly how real clusters run dozens of services behind one load balancer.

Test it without touching DNS:

bash
curl -H "Host: app1.com" 192.168.56.110
curl -H "Host: app2.com" 192.168.56.110   # refresh a few times, pod name changes
curl 192.168.56.110                        # app3

Prepare for the defense. The Ingress is deliberately hidden in the subject's screenshots, so be ready to show kubectl get ingress / describe ingress and explain each rule.

Part 3: K3d + Argo CD = GitOps

Goal: continuous deployment, where Git is the source of truth and the cluster follows it automatically.

K3s vs K3d (they will ask):

K3s is a Kubernetes distribution installed directly on a host or VM.
K3d is a wrapper that runs K3s nodes as Docker containers, so it needs Docker.
Use K3s for real or edge machines. Use K3d for fast, disposable local or CI clusters.

The flow in the diagram:

You push a change to your public GitHub repo (its name must contain a team login, e.g. tat-nguy-iot).
Argo CD, running in the argocd namespace, watches that repo. This is a pull model: the cluster pulls from Git, and nothing pushes into the cluster.
Argo CD notices the manifest changed, for example wil42/playground:v1 → v2, and syncs it into the dev namespace.
Kubernetes pulls the new image from Docker Hub and rolls the pods.

What you'll build:

An install script in p3/scripts: Docker, k3d, kubectl, and optionally the argocd CLI. It must work from scratch during the defense, so test it on a fresh VM.
The cluster: k3d cluster create ... with a port mapping if you want to reach the app on the host.
The namespaces: argocd and dev.
Argo CD itself: installed from its official manifests.
An Argo CD Application resource with:
the repo URL
the path to the manifests
destination namespace dev
syncPolicy.automated (add selfHeal and prune so manual drift gets reverted)
The app: Wil's wil42/playground image on port 8888 is the easy choice. Reach it with kubectl port-forward or a k3d port mapping, then curl localhost:8888.

The demo: change v1 → v2 in Git, push, and watch Argo CD sync. By default it polls about every 3 minutes, and you can hit "Refresh" in the UI to speed it up. Then curl again and see "v2".

Bonus: Replace GitHub with a local GitLab

Install GitLab (latest version, usually via its Helm chart) in a gitlab namespace inside the cluster. Host your manifests repo there and point Argo CD at GitLab's in-cluster URL instead of GitHub.

It's genuinely heavy, so give the VM plenty of RAM (think 8 GB+ for the VM). Remember it's only graded if p1–p3 are flawless.

Repo layout
p1/  Vagrantfile, scripts/, confs/
p2/  Vagrantfile, scripts/, confs/   (k8s YAMLs go in confs)
p3/  scripts/ (install + setup), confs/ (Argo CD Application, etc.)
bonus/ scripts/, confs/
What evaluators really test

Beyond "does it work," they test whether you can explain:

server vs agent
Pod vs Deployment vs Service vs Ingress
why replicas matter
K3s vs K3d
what GitOps means and why a pull model is safer than pushing kubectl apply from CI

If you can draw the traffic path from browser → Traefik → Service → Pod from memory, you're in good shape.