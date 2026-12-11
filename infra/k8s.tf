resource "proxmox_virtual_environment_vm" "kubernetes" {
  for_each = local.k8s.nodes

  name      = each.key
  node_name = each.value.pve_node
  vm_id     = each.value.vm_id
  tags      = ["k8s"]

  clone {
    vm_id = local.base_vm_id[each.value.pve_node]
  }

  cpu {
    cores = 6
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = 12288
    floating  = 12288
  }

  disk {
    interface    = "scsi0"
    datastore_id = "local-zfs"
    size         = 36
  }

  dynamic "disk" {
    for_each = try(each.value.has_hdd, false) ? [1] : []
    content {
      interface    = "scsi2"
      datastore_id = "slow-zfs"
      size         = 2048
    }
  }

  initialization {
    datastore_id = "local-zfs"

    dns {
      servers = local.dns.servers
    }

    ip_config {
      ipv4 {
        address = each.value.ip_address
        gateway = local.k8s.ip_gateway
      }
    }

    user_account {
      keys = [local.keys.ssh.master]
    }
  }
}

resource "cloudflare_dns_record" "k8s" {
  for_each = local.k8s.nodes

  zone_id = var.cloudflare_zone_id
  name    = "${each.key}.k8s.home"
  type    = "A"
  content = split("/", each.value.ip_address)[0]
  ttl     = 1
}

resource "cloudflare_dns_record" "k8s_api" {
  zone_id = var.cloudflare_zone_id
  name    = "api.k8s.home"
  type    = "A"
  content = local.k8s.api_ip_address
  ttl     = 1
}

resource "cloudflare_dns_record" "k8s_gateway_apex" {
  zone_id = var.cloudflare_zone_id
  name    = "home"
  type    = "A"
  content = local.k8s.gateway_ip_address
  ttl     = 1
}

resource "cloudflare_dns_record" "k8s_gateway_wildcard" {
  zone_id = var.cloudflare_zone_id
  name    = "*.home"
  type    = "A"
  content = local.k8s.gateway_ip_address
  ttl     = 1
}
