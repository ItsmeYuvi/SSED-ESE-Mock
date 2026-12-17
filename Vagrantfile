Vagrant.configure("2") do |config|
  config.vm.box = "bento/ubuntu-24.04"
  config.vm.box_check_update = false
  config.vm.network "private_network", ip: "192.168.56.87"
  config.vm.synced_folder ".", "/vagrant", disabled: true
  config.vm.provider "virtualbox" do |vb|
    vb.memory = 1536
    vb.cpus = 2
  end
  config.vm.provision "shell", inline: <<~SHELL
    set -eu
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends docker.io docker-compose-v2 ufw
    usermod -aG docker vagrant
    ufw default deny incoming
    ufw allow 22/tcp
    ufw allow 80/tcp
    ufw --force enable
  SHELL
end
