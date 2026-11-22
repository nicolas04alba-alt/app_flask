// Crea la credencial Secret file "app-docker-env" con el .env (solo si no existe).
import com.cloudbees.plugins.credentials.*
import com.cloudbees.plugins.credentials.domains.Domain
import org.jenkinsci.plugins.plaincredentials.impl.FileCredentialsImpl
import com.cloudbees.plugins.credentials.SecretBytes

def store = SystemCredentialsProvider.getInstance().getStore()
def existe = CredentialsProvider.lookupCredentials(com.cloudbees.plugins.credentials.common.StandardCredentials, jenkins.model.Jenkins.get())
                 .any { it.id == 'app-docker-env' }
def archivo = new File(System.getenv('JENKINS_BASE') + '/app-docker.env')
if (!existe && archivo.exists()) {
    def cred = new FileCredentialsImpl(CredentialsScope.GLOBAL, 'app-docker-env',
        'Variables de PostgreSQL para docker compose (.env)', '.env', SecretBytes.fromBytes(archivo.bytes))
    store.addCredentials(Domain.global(), cred)
}
