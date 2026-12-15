resource "helm_release" "tailscale_operator" {
  name       = "tailscale-operator"
  repository = local.charts["tailscale-operator"].repository
  chart      = "tailscale-operator"
  version    = local.charts["tailscale-operator"].version

  namespace        = "tailscale"
  create_namespace = true

  values = [yamlencode({
    oauth = {
      clientId = var.tailscale_client_id
      audience = "api.tailscale.com/${var.tailscale_client_id}"
    }
    operatorConfig = {
      resources = { requests = { cpu = "10m", memory = "64Mi" } }
    }
  })]
}

resource "helm_release" "argocd" {
  name       = "argocd"
  repository = local.charts["argo-cd"].repository
  chart      = "argo-cd"
  version    = local.charts["argo-cd"].version

  namespace        = "argocd"
  create_namespace = true

  values = [yamlencode({
    global = { domain = "argocd.tail214a5.ts.net" }

    controller = { vpa = { enabled = true, updateMode = "InPlaceOrRecreate" } }
    repoServer = { vpa = { enabled = true, updateMode = "InPlaceOrRecreate" } }
    server     = { vpa = { enabled = true, updateMode = "InPlaceOrRecreate" } }

    extraObjects = [{
      apiVersion = "networking.k8s.io/v1"
      kind       = "Ingress"
      metadata   = { name = "argocd-server" }
      spec = {
        ingressClassName = "tailscale"
        defaultBackend   = { service = { name = "argocd-server", port = { number = 443 } } }
        tls              = [{ hosts = ["argocd"] }]
      }
    }]
  })]

  depends_on = [helm_release.tailscale_operator]
}

resource "helm_release" "argocd_apps" {
  name       = "argocd-apps"
  repository = local.charts["argocd-apps"].repository
  chart      = "argocd-apps"
  version    = local.charts["argocd-apps"].version

  namespace = helm_release.argocd.namespace

  values = [yamlencode({
    applications = {
      apps = {
        project     = "default"
        source      = { repoURL = "https://github.com/acchiao/icarus.git", path = "apps", targetRevision = "main" }
        destination = { server = "https://kubernetes.default.svc", namespace = "argocd" }
        syncPolicy  = { automated = { prune = true, selfHeal = true } }
      }
    }
  })]
}
