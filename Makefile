# databases-compared — convenience targets.
# MySQL/Postgres/Mongo self-seed on first boot via their initdb hooks.
# Redis and Cassandra have no such hook, so `make seed` loads them explicitly.

.PHONY: up down seed reset mysql pg mongo redis cassandra ps logs demo

up:            ## start all five engines
	docker compose up -d
	@echo "Waiting for engines to report healthy..."
	@until [ "$$(docker inspect -f '{{.State.Health.Status}}' dbc-cassandra 2>/dev/null)" = "healthy" ]; do \
		printf "."; sleep 3; done; echo " ready."

seed: up       ## load Redis + Cassandra (SQL/Mongo already seeded on boot)
	@echo "Seeding Redis..."
	@# redis-cli pipe mode has no comment syntax — strip # lines and blanks first.
	grep -vE '^\s*(#|$$)' seed/redis/seed.redis | docker exec -i dbc-redis redis-cli
	@echo "Seeding Cassandra..."
	docker exec -i dbc-cassandra cqlsh < seed/cassandra/init.cql
	@echo "All engines seeded. Try:  make demo"

down:          ## stop and delete all data
	docker compose down -v

reset: down up seed   ## nuke and reload everything

mysql:         ## open a MySQL shell on the shop db
	docker exec -it dbc-mysql mysql -uroot -proot shop

pg:            ## open a psql shell on the shop db
	docker exec -it dbc-postgres psql -U postgres -d shop

mongo:         ## open a mongosh shell on the shop db
	docker exec -it dbc-mongo mongosh shop

redis:         ## open a redis-cli shell
	docker exec -it dbc-redis redis-cli

cassandra:     ## open a cqlsh shell on the shop keyspace
	docker exec -it dbc-cassandra cqlsh -k shop

ps:            ## show container + health status
	docker compose ps

logs:          ## tail all logs
	docker compose logs -f

demo:          ## run "orders for user 1" against every engine at once
	bash scripts/demo.sh

help:          ## list targets
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'
