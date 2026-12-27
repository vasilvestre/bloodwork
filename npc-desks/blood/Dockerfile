# The trial desk: Sanguine's server, what runs beside it (npc-helper) and three tools in Blood, made by build.sh. git and curl stay: nothing in Blood replaces them fully yet.
FROM npc-desk
USER root
RUN apt-get purge -y jq less btop && apt-get autoremove -y
COPY --chmod=755 blood/bin/ /usr/local/bin/
RUN ln -s bjq /usr/local/bin/jq && ln -s bls /usr/local/bin/less && ln -s bloodtop /usr/local/bin/btop \
 && printf '#!/bin/sh\nexec npc-helper mission "$1"\n' > /usr/local/bin/mission
USER npc
