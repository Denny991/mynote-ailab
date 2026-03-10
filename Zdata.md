## 
```shell

docker run -td \
     -v /usr/src:/usr/src \
     -v /lib/modules:/lib/modules \
     -v /dev:/dev \
     -v /share:/share \
     -v /data:/data \
     -v /datapool:/datapool \
     -w /datapool/tangzhiyi/tianshu \
     --name tangzhiyi_test \
     --network host \
     --privileged \
     --cap-add=ALL \
     --ipc=host \
     --pid=host \
     --group-add=video \
     -p 12000-13000:12000-13000 \
     corex:4.2.0  /bin/bash




docker run -td \
     -v /usr/src:/usr/src \
     -v /lib/modules:/lib/modules \
     -v /dev:/dev \
     -v /share:/share \
     -v /data:/data \
     -v /datapool:/datapool \
     -w /datapool/tangzhiyi/tianshu \
     --name lt_tianshou \
     --network host \
     --privileged \
     --cap-add=ALL \
     --ipc=host \
     --pid=host \
     --group-add=video \
     -p 12000-13000:12000-13000 \
     corex:4.2.0  /bin/bash