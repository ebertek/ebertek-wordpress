#!/usr/bin/env bash
set -Eeuo pipefail

image=${1:?pass the image name}
containers=()
trap 'if (("${#containers[@]}")); then docker rm -fv "${containers[@]}" >/dev/null; fi' EXIT

wait_for_health() {
	local container=$1 expected=$2 actual
	for ((attempt = 0; attempt < 30; attempt++)); do
		actual=$(docker inspect --format '{{.State.Health.Status}}' "$container")
		if [[ $actual == "$expected" ]]; then
			return 0
		fi
		sleep 2
	done
	docker inspect --format '{{json .State.Health}}' "$container" >&2
	return 1
}

tests/healthcheck.sh

docker run --rm --entrypoint php "$image" -r \
	'if (PHP_MAJOR_VERSION !== 8 || PHP_MINOR_VERSION !== 5) { exit(1); }'
docker run --rm --entrypoint php "$image" -r \
	'foreach (["mysqli", "intl", "pdo_mysql", "imagick", "gd", "zip"] as $ext) { if (!extension_loaded($ext)) { fwrite(STDERR, "$ext missing\n"); exit(1); } }'
docker run --rm --entrypoint php-fpm "$image" -t
test "$(docker image inspect "$image" --format '{{.Config.User}}')" = www-data

running=$(docker run --detach "$image")
containers+=("$running")
wait_for_health "$running" healthy

without_fpm=$(docker run --detach --health-interval=2s --health-retries=1 \
	--health-start-period=1s --entrypoint sleep "$image" 120)
containers+=("$without_fpm")
docker exec "$without_fpm" php-fpm -t
wait_for_health "$without_fpm" unhealthy
