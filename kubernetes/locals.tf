locals {
  charts = { for chart in yamldecode(file("${path.module}/Chart.yaml")).dependencies : chart.name => chart }
}
