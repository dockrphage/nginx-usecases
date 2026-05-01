Vagrant.configure("2") do |config|
  config.vm.box = "ubuntu/jammy64"

  # Disable Guest Additions auto-installation
  config.vbguest.auto_update = false
  config.vbguest.no_install = true

  # Use rsync instead of VirtualBox shared folders
  config.vm.synced_folder ".", "/vagrant", type: "rsync"

  config.vm.network "private_network", ip: "192.168.56.10"

  config.vm.provider "virtualbox" do |vb|
    vb.memory = "512"
    vb.cpus = 1
  end

  config.vm.provision "ansible_local" do |ansible|
    ansible.playbook = "playbooks/main.yml"
    ansible.install_mode = "pip"
    ansible.version = "latest"
    ansible.extra_vars = {
      ansible_python_interpreter: "/usr/bin/python3"
    }
    ansible.verbose = true
  end
end

