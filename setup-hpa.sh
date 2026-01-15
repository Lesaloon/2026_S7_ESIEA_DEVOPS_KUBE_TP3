#!/bin/bash

# Script de configuration du HPA (Horizontal Pod Autoscaler)
# pour le déploiement microsvc

echo "=== Configuration du HPA pour microsvc ==="
echo ""

# Créer le HPA avec les paramètres :
# - min: 1 replica
# - max: 4 replicas
# - cpu-percent: 5% (seuil bas pour démo)
echo "Création du HPA..."
kubectl autoscale deployment microsvc --cpu-percent=5 --min=1 --max=4

echo ""
echo "=== Vérification de la création du HPA ==="
echo ""

# Vérifier l'état du HPA
echo "État du HPA :"
kubectl get hpa

echo ""
echo "=== Détails complets du HPA ==="
echo ""
kubectl describe hpa microsvc

echo ""
echo "✅ HPA configuré avec succès!"
echo ""
echo "Pour surveiller le scaling en temps réel, exécutez :"
echo "  kubectl get hpa -w"
echo ""
