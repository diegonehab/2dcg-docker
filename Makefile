.PHONY: build push run share

TARGET:=linux
IMG:=diegonehab/vg-$(TARGET)
IMG_FILE:=$(TARGET).Dockerfile

build:
	docker build -t $(IMG) -f $(IMG_FILE) .

push: build
	docker push $(IMG)

pull:
	docker pull $(IMG)

run:
	docker run \
		 -e USER=$$(id -u -n) \
	     -e GROUP=$$(id -g -n) \
		 -e UID=$$(id -u) \
		 -e GID=$$(id -g) \
		 -v `pwd`:/home/$$(id -u -n)/host \
		 -it \
		 -w /home/$$(id -u -n) \
		 --rm $(IMG)

run-as-root:
	docker run \
		 -v `pwd`:/host \
		 -it \
		 -w /host \
		 --rm $(IMG)
