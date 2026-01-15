# TP Kubernetes - Microservice avec Auto-Scaling (HPA)

## 📋 Vue d'ensemble

Ce TP couvre le déploiement d'un microservice sur Kubernetes avec configuration de l'**Horizontal Pod Autoscaler (HPA)** pour gérer automatiquement le nombre de replicas en fonction de la consommation CPU.

### Objectifs :
- ✅ Déployer un microservice sur Kubernetes
- ✅ Exposer le microservice via un Service
- ✅ Configurer l'auto-scaling horizontal (HPA)
- ✅ Tester le scaling avec une charge de travail (BusyBox)

---

## 🔧 Prérequis

- **Minikube** démarré et en cours d'exécution
- **kubectl** configuré
- **Metrics Server** installé (vérifié automatiquement)

### Vérifier les prérequis :
```bash
minikube status
kubectl get deployment -n kube-system | grep metrics-server
kubectl api-resources | grep -i hpa
```

---

## 📁 Fichiers du projet

```
├── deployment.yml        # Déploiement du microservice + Service
├── infinite-calls.yml    # Configuration BusyBox pour load testing
├── setup-hpa.sh          # Script de configuration du HPA
└── README.md             # Ce fichier
```

---

## 🚀 Exécution pas à pas

### **Phase 1 : Déploiement du microservice**

Déployer le microservice et son service :
```bash
kubectl apply -f deployment.yml
```

Vérifier que le déploiement est créé :
```bash
kubectl get deployments
kubectl get svc
```

Attendre que le pod soit prêt :
```bash
kubectl get pods -w
# Ou
kubectl wait --for=condition=ready pod -l run=microsvc --timeout=300s
```

Tester l'accès au microservice (dans un terminal séparé) :
```bash
kubectl port-forward svc/microsvc 8080:8080
```

Dans un autre terminal, tester l'endpoint :
```bash
curl http://localhost:8080/employee
```

Vous devriez voir une réponse JSON avec des données d'employés.

---

### **Phase 2 : Configuration du HPA**

Exécuter le script de configuration du HPA :
```bash
bash setup-hpa.sh
```

Cela créera un HPA avec :
- **Min replicas** : 1
- **Max replicas** : 4
- **Seuil CPU** : 5% (bas pour démo - facile à déclencher)

Vérifier l'état du HPA :
```bash
kubectl get hpa
```

⚠️ **Note** : Initialement, les métriques peuvent afficher `<unknown>`. C'est normal - Metrics Server prend quelques secondes pour collecter les données.

Afficher les détails complets :
```bash
kubectl describe hpa microsvc
```

---

### **Phase 3 : Déclenchement du load testing**

Déployer BusyBox qui enverra des requêtes infinies au microservice :
```bash
kubectl apply -f infinite-calls.yml
```

Vérifier que le pod BusyBox est prêt :
```bash
kubectl get pods -l app=infinite-calls
```

Vérifier que les requêtes sont bien envoyées (logs du BusyBox) :
```bash
kubectl logs -f deployment/infinite-calls | head -50
```

Vous devriez voir beaucoup de sortie HTML (réponses du microservice).

---

### **Phase 4 : Observation du scaling**

Pendant que BusyBox envoie des requêtes, observer le scaling en temps réel.

**Terminal 1 - Surveiller le HPA :**
```bash
kubectl get hpa -w
```

Vous verrez :
- L'utilisation CPU augmenter (de `<unknown>` à ~90-100%)
- Le nombre de replicas augmenter (de 1 à 4)

**Terminal 2 - Surveiller les pods :**
```bash
kubectl get pods -l run=microsvc -w
```

Vous verrez les nouveaux pods se créer en temps réel.

**Terminal 3 - Détails du HPA :**
```bash
kubectl describe hpa microsvc
```

Cherchez les événements sous "Events:" pour voir l'historique du scaling.

---

### **Phase 5 : Scale-down (optionnel)**

Une fois que vous avez observé le scaling up, arrêtez le load testing :
```bash
kubectl delete deployment infinite-calls
```

Puis observez le scale-down après quelques minutes :
```bash
kubectl get hpa -w
kubectl get pods -l run=microsvc -w
```

L'utilisation CPU baissera et les pods seront supprimés jusqu'à revenir au minimum (1 replica).

---

## 📊 Commandes de monitoring et diagnostic

### Vérifier l'état global
```bash
# Vue d'ensemble
kubectl get all

# Seulement les pods du microservice
kubectl get pods -l run=microsvc

# Seulement les services
kubectl get svc
```

### Monitorer le HPA
```bash
# État instantané
kubectl get hpa

# État en temps réel (watch mode)
kubectl get hpa -w

# Détails complets avec événements
kubectl describe hpa microsvc

# Détails du déploiement
kubectl describe deployment microsvc
```

### Logs et débogage
```bash
# Logs du pod microsvc
kubectl logs <POD_NAME>
kubectl logs -l run=microsvc

# Logs du pod BusyBox
kubectl logs -l app=infinite-calls

# Accès shell au pod (debug)
kubectl exec -it <POD_NAME> -- /bin/sh
```

### Ressources utilisées
```bash
# Utilisation CPU/mémoire des pods
kubectl top pods

# Utilisation des nœuds
kubectl top nodes

# Métriques détaillées
kubectl get --raw /apis/metrics.k8s.io/v1beta1/nodes
```

---

## 🧹 Nettoyage complet

Supprimer tous les deployments créés :
```bash
# Supprimer le BusyBox (si toujours actif)
kubectl delete deployment infinite-calls

# Supprimer le HPA
kubectl delete hpa microsvc

# Supprimer le microservice et service
kubectl delete -f deployment.yml
```

Ou en une seule commande :
```bash
kubectl delete deployment microsvc infinite-calls && kubectl delete hpa microsvc && kubectl delete svc microsvc
```

---

## 📈 Résultats attendus

| Étape | État CPU | Replicas | Pods |
|-------|----------|----------|------|
| **Avant load test** | ~0% | 1 | 1/1 running |
| **Pendant load test** | ~90-100% | 4 | 4/4 running |
| **Après arrêt load test** | ~0% | 1 | 1/1 running |

---

## 🔍 Métriques clés à observer

1. **CPU Usage** : Doit passer de ~0% à ~90-100% lors du load test
2. **Replica Count** : Doit passer de 1 à 4 quand CPU > 5%
3. **HPA Events** : Vérifier les événements `SuccessfulRescale`
4. **Pod Status** : Tous les pods doivent être en état `Running`

---

## ⚙️ Configuration du HPA

Le script `setup-hpa.sh` crée un HPA avec ces paramètres :

```yaml
Min replicas:     1
Max replicas:     4
Target CPU:       5% (de la limite CPU demandée)
```

Pour modifier le seuil CPU, exécutez :
```bash
kubectl delete hpa microsvc
kubectl autoscale deployment microsvc --cpu-percent=<NOUVEAU_POURCENTAGE> --min=1 --max=4
```

Exemples :
- `--cpu-percent=5` : très bas (facile à déclencher en démo)
- `--cpu-percent=50` : réaliste pour la production
- `--cpu-percent=80` : seuil élevé

---

## 🐛 Troubleshooting

### Les métriques affichent `<unknown>`
- **Cause** : Metrics Server n'a pas eu le temps de collecter les données
- **Solution** : Attendre 30-60 secondes et vérifier à nouveau

### Le HPA ne scale pas
- Vérifier que les pods ont des `requests` CPU configurées dans le manifest
- Vérifier que Metrics Server est actif : `kubectl get deployment -n kube-system metrics-server`
- Attendre que les métriques s'affichent (pas `<unknown>`)

### BusyBox ne envoie pas de requêtes
- Vérifier les logs : `kubectl logs -f deployment/infinite-calls`
- Vérifier que le microservice est accessible : `kubectl get svc microsvc`
- Tester manuellement : `kubectl exec -it <BUSYBOX_POD> -- wget -O- http://microsvc:8080/employee`

### Port-forward ne fonctionne pas
- Vérifier que le service existe : `kubectl get svc microsvc`
- Essayer sans le port-forward : `kubectl exec -it <MICROSVC_POD> -- curl localhost:8080/employee`

---

## 📚 Ressources supplémentaires

- [Documentation Kubernetes HPA](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)
- [Metrics Server](https://github.com/kubernetes-sigs/metrics-server)
- [kubectl cheat sheet](https://kubernetes.io/docs/reference/kubectl/cheatsheet/)

---

## 📝 Notes

- Ce TP utilise un seuil CPU de **5%** pour faciliter la démonstration. En production, utilisez un seuil plus réaliste comme 50-80%.
- BusyBox est une image très légère (~1MB) idéale pour le load testing.
- Le microservice utilisé est l'image Docker Hub `prateeksingh1590/microsvc:1.1`.

---

**Créé pour le TP Kubernetes - ESIEA DEVOPS 2026**
