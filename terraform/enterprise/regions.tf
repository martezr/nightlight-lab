# Latency values are round trip. Sites in the same region see the region's
# own values; pairs of regions use nightlight_region_latency.

resource "nightlight_region" "us_east" {
  name        = "us-east"
  description = "Ashburn, Boston, New York"
  latency_ms  = 4
  jitter_ms   = 1
}

resource "nightlight_region" "us_central" {
  name        = "us-central"
  description = "Dallas, Chicago, Denver"
  latency_ms  = 6
  jitter_ms   = 1
}

resource "nightlight_region" "us_west" {
  name        = "us-west"
  description = "Phoenix, Seattle, San Diego"
  latency_ms  = 6
  jitter_ms   = 1
}

resource "nightlight_region_latency" "east_central" {
  region_a   = nightlight_region.us_east.id
  region_b   = nightlight_region.us_central.id
  latency_ms = 28
  jitter_ms  = 2
}

resource "nightlight_region_latency" "east_west" {
  region_a   = nightlight_region.us_east.id
  region_b   = nightlight_region.us_west.id
  latency_ms = 62
  jitter_ms  = 3
}

resource "nightlight_region_latency" "central_west" {
  region_a   = nightlight_region.us_central.id
  region_b   = nightlight_region.us_west.id
  latency_ms = 36
  jitter_ms  = 2
}
